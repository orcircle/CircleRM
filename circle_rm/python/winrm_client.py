#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
CircleRM Python WinRM Client - 全流式守护进程

所有命令都流式输出，支持多会话并发，协议统一
"""

import json
import sys
import threading
import uuid
import logging
from datetime import datetime
from pypsrp.wsman import WSMan
from pypsrp.powershell import PowerShell, RunspacePool
import time

# 配置日志输出到 stderr
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    stream=sys.stderr
)
logger = logging.getLogger(__name__)

class WinRMSession:
    """单个 WinRM 会话"""

    def __init__(self, session_id, host, username, password, transport='ntlm', port=5985, use_https=False):
        self.session_id = session_id
        self.host = host
        self.username = username
        self.password = password
        self.transport = transport
        self.port = port
        self.use_https = use_https
        
        self.pool = None
        self.is_connected = False
        self.current_directory = None
        self.created_at = datetime.now()
        self.last_activity = datetime.now()
        self.command_count = 0
        self.lock = threading.Lock()

    def connect(self):
        """建立连接"""
        try:
            wsman = WSMan(
                server=self.host,
                port=self.port,
                username=self.username,
                password=self.password,
                auth=self.transport,
                ssl=self.use_https,
                cert_validation=False
            )

            self.pool = RunspacePool(wsman)
            self.pool.open()

            # 获取初始目录
            ps = PowerShell(self.pool)
            ps.add_script("Get-Location | Select-Object -ExpandProperty Path")
            ps.invoke()

            if ps.had_errors:
                raise Exception("连接测试失败")

            self.current_directory = ps.output[0] if ps.output else "C:\\"
            self.is_connected = True
            self.last_activity = datetime.now()

            logger.info(f"会话 {self.session_id} 连接成功")
            return True

        except Exception as e:
            logger.error(f"会话 {self.session_id} 连接失败: {str(e)}")
            raise

    def execute_command_stream(self, command, response_callback, job_id):
        """真正的流式执行命令，逐行回调输出"""
        with self.lock:
            if not self.is_connected or not self.pool:
                response_callback({'type': 'error', 'data': '会话未连接', 'job_id': job_id})
                return
            self.last_activity = datetime.now()
            self.command_count += 1
            ps = PowerShell(self.pool)
            ps.add_script(command)
            ps.begin_invoke()

            try:
                # 添加超时机制 - 默认5分钟超时
                timeout_seconds = 300
                start_time = time.time()
                
                # 遍历轮询直到完成
                while True:
                    # 检查超时
                    if time.time() - start_time > timeout_seconds:
                        response_callback({'type': 'error', 'data': f'命令执行超时 ({timeout_seconds}秒)', 'job_id': job_id})
                        try:
                            ps.stop()
                        except:
                            pass
                        return

                    ps.poll_invoke()

                    # 实时读取 Stdout
                    while ps.output:
                        line = str(ps.output.pop(0)).strip()
                        if line:
                            response_callback({'type': 'stdout', 'data': line, 'job_id': job_id})

                    # 实时读取 Stderr
                    while ps.streams.error:
                        err = str(ps.streams.error.pop(0)).strip()
                        if err:
                            response_callback({'type': 'stderr', 'data': err, 'job_id': job_id})

                    # 检查PowerShell状态 - 使用正确的状态枚举
                    from pypsrp.complex_objects import PSInvocationState
                    
                    if ps.state in [PSInvocationState.COMPLETED, PSInvocationState.FAILED, PSInvocationState.STOPPED]:
                        break
                    
                    # 如果状态是Running，继续轮询
                    if ps.state == PSInvocationState.RUNNING:
                        time.sleep(0.1)
                        continue
                    
                    # 其他未知状态，也退出循环
                    logger.warning(f"PowerShell未知状态: {ps.state}")
                    break

                ps.end_invoke()

                # 完成回调
                response_callback({
                    'type': 'complete',
                    'success': not ps.had_errors,
                    'current_directory': self.current_directory,
                    'job_id': job_id
                })

            except Exception as e:
                response_callback({'type': 'error', 'data': str(e), 'job_id': job_id})

    def close(self):
        """关闭会话"""
        with self.lock:
            if self.pool:
                try:
                    self.pool.close()
                except:
                    pass
            self.is_connected = False
            logger.info(f"会话 {self.session_id} 已关闭")


class WinRMClient:
    """WinRM 客户端主类"""

    def __init__(self):
        self.sessions = {}  # session_id -> WinRMSession
        self.sessions_lock = threading.Lock()
        self.running = True

    def send_response(self, response):
        """发送响应"""
        print(json.dumps(response, ensure_ascii=False), flush=True)

    def handle_connect(self, data):
        """处理连接请求"""
        def connect_async():
            try:
                session_id = str(uuid.uuid4())[:12]
                session = WinRMSession(
                    session_id=session_id,
                    host=data['host'],
                    username=data['username'],
                    password=data['password'],
                    transport=data.get('transport', 'ntlm'),
                    port=data.get('port', 5985),
                    use_https=data.get('use_https', False)
                )

                session.connect()

                with self.sessions_lock:
                    self.sessions[session_id] = session

                self.send_response({
                    'action': 'connect',
                    'success': True,
                    'session_id': session_id,
                    'current_directory': session.current_directory
                })

            except Exception as e:
                self.send_response({
                    'action': 'connect',
                    'success': False,
                    'error': str(e)
                })

        # 在新线程中处理连接
        thread = threading.Thread(target=connect_async, daemon=True)
        thread.start()

    def handle_execute(self, data):
        """处理执行命令请求（全流式）"""
        def stream_callback(msg):
            msg['action'] = 'execute_stream'
            msg['session_id'] = data['session_id']
            self.send_response(msg)

        session_id = data['session_id']
        command = data['command']
        job_id = str(uuid.uuid4())[:8]
        with self.sessions_lock:
            session = self.sessions.get(session_id)
        if not session:
            self.send_response({
                'action': 'execute_stream',
                'success': False,
                'error': f'会话不存在: {session_id}',
                'session_id': session_id,
                'job_id': job_id
            })
            return
        thread = threading.Thread(target=session.execute_command_stream, args=(command, stream_callback, job_id), daemon=True)
        thread.start()

    def handle_disconnect(self, data):
        """处理断开连接请求"""
        try:
            session_id = data['session_id']

            with self.sessions_lock:
                session = self.sessions.pop(session_id, None)

            if session:
                session.close()
                self.send_response({
                    'action': 'disconnect',
                    'success': True,
                    'message': f'会话 {session_id} 已断开'
                })
            else:
                self.send_response({
                    'action': 'disconnect',
                    'success': False,
                    'error': f'会话不存在: {session_id}'
                })

        except Exception as e:
            self.send_response({
                'action': 'disconnect',
                'success': False,
                'error': str(e)
            })

    def handle_list(self, data):
        """处理列出会话请求"""
        try:
            with self.sessions_lock:
                sessions_info = []
                for sid, session in self.sessions.items():
                    sessions_info.append({
                        'session_id': sid,
                        'host': session.host,
                        'is_connected': session.is_connected,
                        'current_directory': session.current_directory,
                        'created_at': session.created_at.isoformat(),
                        'last_activity': session.last_activity.isoformat(),
                        'command_count': session.command_count
                    })

            self.send_response({
                'action': 'list',
                'success': True,
                'sessions': sessions_info,
                'count': len(sessions_info)
            })

        except Exception as e:
            self.send_response({
                'action': 'list',
                'success': False,
                'error': str(e)
            })

    def handle_exit(self, data):
        """处理退出请求"""
        logger.info("收到退出请求")

        with self.sessions_lock:
            for session in self.sessions.values():
                try:
                    session.close()
                except:
                    pass
            self.sessions.clear()

        self.running = False
        self.send_response({
            'action': 'exit',
            'success': True,
            'message': '客户端已退出'
        })

    def run(self):
        """主循环：while 循环接收命令"""
        logger.info("WinRM 客户端启动，等待命令...")

        # 发送启动成功消息给Dart客户端
        self.send_response({
            'action': 'ready',
            'success': True,
            'message': 'WinRM daemon ready'
        })

        while self.running:
            try:
                # 从 stdin 读取命令
                line = sys.stdin.readline()
                if not line:
                    break

                line = line.strip()
                if not line:
                    continue

                # 解析请求
                try:
                    request = json.loads(line)
                except json.JSONDecodeError as e:
                    self.send_response({
                        'success': False,
                        'error': f'无效的 JSON: {str(e)}'
                    })
                    continue

                # 路由到对应处理函数
                action = request.get('action')
                if action == 'connect':
                    self.handle_connect(request)
                elif action == 'execute':
                    self.handle_execute(request)
                elif action == 'disconnect':
                    self.handle_disconnect(request)
                elif action == 'list':
                    self.handle_list(request)
                elif action == 'exit':
                    self.handle_exit(request)
                else:
                    self.send_response({
                        'success': False,
                        'error': f'未知动作: {action}'
                    })

            except KeyboardInterrupt:
                logger.info("收到中断信号")
                break
            except Exception as e:
                logger.error(f"处理请求时出错: {str(e)}")
                self.send_response({
                    'success': False,
                    'error': str(e)
                })

        # 清理
        logger.info("正在关闭所有会话...")
        with self.sessions_lock:
            for session in self.sessions.values():
                try:
                    session.close()
                except:
                    pass

        logger.info("WinRM 客户端已退出")


def main():
    """主入口"""
    client = WinRMClient()
    client.run()


if __name__ == '__main__':
    main() 