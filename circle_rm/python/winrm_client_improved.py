#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
CircleRM Python WinRM Client - 改进版本，解决上下文管理问题

主要改进:
1. 显式资源清理
2. 更好的错误处理
3. 会话生命周期管理
4. 并发安全改进
"""

import json
import sys
import threading
import uuid
import logging
import weakref
from datetime import datetime, timedelta
from contextlib import contextmanager
from typing import Dict, Optional, Callable, Any
from pypsrp.wsman import WSMan
from pypsrp.powershell import PowerShell, RunspacePool
from pypsrp.complex_objects import PSInvocationState
import time
import traceback

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    stream=sys.stderr
)
logger = logging.getLogger(__name__)

class PowerShellInstance:
    """PowerShell实例包装器，确保资源正确清理"""
    
    def __init__(self, pool: RunspacePool):
        self.pool = pool
        self.ps = PowerShell(pool)
        self.created_at = datetime.now()
        self.is_disposed = False
        
    def __enter__(self):
        return self.ps
        
    def __exit__(self, exc_type, exc_val, exc_tb):
        self.dispose()
        
    def dispose(self):
        """显式清理PowerShell实例"""
        if not self.is_disposed:
            try:
                if hasattr(self.ps, 'dispose'):
                    self.ps.dispose()
                elif hasattr(self.ps, 'stop'):
                    self.ps.stop()
                # 清理输出流
                if hasattr(self.ps, 'output'):
                    self.ps.output.clear()
                if hasattr(self.ps, 'streams') and hasattr(self.ps.streams, 'error'):
                    self.ps.streams.error.clear()
            except Exception as e:
                logger.warning(f"PowerShell实例清理时出错: {e}")
            finally:
                self.is_disposed = True

class WinRMSession:
    """改进的WinRM会话类，添加资源管理和并发控制"""

    def __init__(self, session_id: str, host: str, username: str, password: str, 
                 transport: str = 'ntlm', port: int = 5985, use_https: bool = False):
        self.session_id = session_id
        self.host = host
        self.username = username
        self.password = password
        self.transport = transport
        self.port = port
        self.use_https = use_https
        
        # 会话状态
        self.pool: Optional[RunspacePool] = None
        self.wsman: Optional[WSMan] = None
        self.is_connected = False
        self.current_directory: Optional[str] = None
        self.created_at = datetime.now()
        self.last_activity = datetime.now()
        self.command_count = 0
        
        # 并发控制
        self.lock = threading.RLock()  # 使用可重入锁
        self.active_commands = set()  # 跟踪活跃命令
        
        # 资源清理
        self._disposed = False
        self._cleanup_callbacks = []

    def connect(self) -> bool:
        """建立连接，改进错误处理和资源管理"""
        with self.lock:
            if self.is_connected:
                return True
                
            try:
                logger.info(f"正在连接会话 {self.session_id} 到 {self.host}:{self.port}")
                
                # 创建WSMan连接
                self.wsman = WSMan(
                    server=self.host,
                    port=self.port,
                    username=self.username,
                    password=self.password,
                    auth=self.transport,
                    ssl=self.use_https,
                    cert_validation=False,
                    connection_timeout=30,  # 添加连接超时
                    read_timeout=300,       # 添加读取超时
                )

                # 创建RunspacePool
                self.pool = RunspacePool(self.wsman)
                self.pool.open()
                
                # 注册清理回调
                self._cleanup_callbacks.append(lambda: self._close_pool())
                self._cleanup_callbacks.append(lambda: self._close_wsman())

                # 测试连接并获取初始目录
                with PowerShellInstance(self.pool) as ps:
                    ps.add_script("Get-Location | Select-Object -ExpandProperty Path")
                    ps.invoke()

                    if ps.had_errors:
                        error_messages = [str(err) for err in ps.streams.error]
                        raise Exception(f"连接测试失败: {'; '.join(error_messages)}")

                    self.current_directory = ps.output[0] if ps.output else "C:\\"

                self.is_connected = True
                self.last_activity = datetime.now()
                logger.info(f"会话 {self.session_id} 连接成功，当前目录: {self.current_directory}")
                return True

            except Exception as e:
                logger.error(f"会话 {self.session_id} 连接失败: {str(e)}")
                self._cleanup_connection_resources()
                raise

    def execute_command_stream(self, command: str, response_callback: Callable, job_id: str):
        """改进的流式命令执行，增强资源管理"""
        with self.lock:
            if not self.is_connected or not self.pool:
                response_callback({
                    'type': 'error', 
                    'data': '会话未连接', 
                    'job_id': job_id
                })
                return

            if job_id in self.active_commands:
                response_callback({
                    'type': 'error', 
                    'data': f'命令 {job_id} 已在执行中', 
                    'job_id': job_id
                })
                return

            self.active_commands.add(job_id)
            self.last_activity = datetime.now()
            self.command_count += 1

        # 在锁外执行命令以避免长时间阻塞
        try:
            self._execute_command_internal(command, response_callback, job_id)
        finally:
            with self.lock:
                self.active_commands.discard(job_id)

    def _execute_command_internal(self, command: str, response_callback: Callable, job_id: str):
        """内部命令执行逻辑"""
        ps_instance = None
        try:
            # 创建PowerShell实例
            ps_instance = PowerShellInstance(self.pool)
            ps = ps_instance.ps
            
            ps.add_script(command)
            ps.begin_invoke()

            # 执行循环
            timeout_seconds = 300
            start_time = time.time()
            
            while True:
                # 检查超时
                if time.time() - start_time > timeout_seconds:
                    response_callback({
                        'type': 'error', 
                        'data': f'命令执行超时 ({timeout_seconds}秒)', 
                        'job_id': job_id
                    })
                    try:
                        ps.stop()
                    except:
                        pass
                    return

                ps.poll_invoke()

                # 实时读取输出
                self._process_output_streams(ps, response_callback, job_id)

                # 检查执行状态
                if ps.state in [PSInvocationState.COMPLETED, PSInvocationState.FAILED, PSInvocationState.STOPPED]:
                    break
                elif ps.state == PSInvocationState.RUNNING:
                    time.sleep(0.1)
                else:
                    logger.warning(f"PowerShell未知状态: {ps.state}")
                    break

            ps.end_invoke()

            # 更新当前目录
            try:
                self._update_current_directory()
            except Exception as e:
                logger.warning(f"更新当前目录失败: {e}")

            # 发送完成回调
            response_callback({
                'type': 'complete',
                'success': not ps.had_errors,
                'current_directory': self.current_directory,
                'job_id': job_id
            })

        except Exception as e:
            logger.error(f"命令执行异常: {e}")
            logger.error(traceback.format_exc())
            response_callback({
                'type': 'error', 
                'data': str(e), 
                'job_id': job_id
            })
        finally:
            # 确保PowerShell实例被清理
            if ps_instance:
                ps_instance.dispose()

    def _process_output_streams(self, ps: PowerShell, response_callback: Callable, job_id: str):
        """处理PowerShell输出流"""
        # 处理标准输出
        while ps.output:
            try:
                line = str(ps.output.pop(0)).strip()
                if line:
                    response_callback({
                        'type': 'stdout', 
                        'data': line, 
                        'job_id': job_id
                    })
            except Exception as e:
                logger.warning(f"处理stdout时出错: {e}")

        # 处理错误输出
        while ps.streams.error:
            try:
                err = str(ps.streams.error.pop(0)).strip()
                if err:
                    response_callback({
                        'type': 'stderr', 
                        'data': err, 
                        'job_id': job_id
                    })
            except Exception as e:
                logger.warning(f"处理stderr时出错: {e}")

    def _update_current_directory(self):
        """更新当前目录"""
        if not self.pool:
            return
            
        try:
            with PowerShellInstance(self.pool) as ps:
                ps.add_script("Get-Location | Select-Object -ExpandProperty Path")
                ps.invoke()
                
                if ps.output and not ps.had_errors:
                    self.current_directory = str(ps.output[0]).strip()
        except Exception as e:
            logger.warning(f"获取当前目录失败: {e}")

    def _cleanup_connection_resources(self):
        """清理连接资源"""
        for callback in reversed(self._cleanup_callbacks):
            try:
                callback()
            except Exception as e:
                logger.warning(f"清理回调执行失败: {e}")
        self._cleanup_callbacks.clear()

    def _close_pool(self):
        """关闭RunspacePool"""
        if self.pool:
            try:
                self.pool.close()
            except Exception as e:
                logger.warning(f"关闭RunspacePool失败: {e}")
            finally:
                self.pool = None

    def _close_wsman(self):
        """关闭WSMan连接"""
        if self.wsman:
            try:
                # WSMan通常会自动清理，但我们显式设置为None
                pass
            except Exception as e:
                logger.warning(f"关闭WSMan失败: {e}")
            finally:
                self.wsman = None

    def close(self):
        """关闭会话"""
        with self.lock:
            if self._disposed:
                return

            logger.info(f"正在关闭会话 {self.session_id}")
            
            # 等待活跃命令完成或超时
            max_wait = 5  # 最多等待5秒
            wait_start = time.time()
            while self.active_commands and (time.time() - wait_start) < max_wait:
                time.sleep(0.1)
            
            if self.active_commands:
                logger.warning(f"会话 {self.session_id} 关闭时仍有活跃命令: {self.active_commands}")

            self._cleanup_connection_resources()
            self.is_connected = False
            self._disposed = True
            
            logger.info(f"会话 {self.session_id} 已关闭")

    def __del__(self):
        """析构函数，确保资源清理"""
        if not self._disposed:
            try:
                self.close()
            except:
                pass

class WinRMClient:
    """改进的WinRM客户端，增强并发和错误处理"""

    def __init__(self):
        self.sessions: Dict[str, WinRMSession] = {}
        self.sessions_lock = threading.RLock()
        self.running = True
        self.command_counter = 0
        
        # 会话清理任务
        self._cleanup_timer = None
        self._start_cleanup_task()

    def _start_cleanup_task(self):
        """启动定期清理任务"""
        def cleanup_inactive_sessions():
            if not self.running:
                return
                
            try:
                current_time = datetime.now()
                inactive_sessions = []
                
                with self.sessions_lock:
                    for session_id, session in self.sessions.items():
                        # 清理超过1小时未活动的会话
                        if (current_time - session.last_activity) > timedelta(hours=1):
                            inactive_sessions.append(session_id)
                
                for session_id in inactive_sessions:
                    logger.info(f"清理非活跃会话: {session_id}")
                    self.handle_disconnect({'session_id': session_id})
                    
            except Exception as e:
                logger.error(f"清理任务出错: {e}")
            finally:
                if self.running:
                    # 每30分钟运行一次清理
                    self._cleanup_timer = threading.Timer(1800, cleanup_inactive_sessions)
                    self._cleanup_timer.daemon = True
                    self._cleanup_timer.start()

        cleanup_inactive_sessions()

    def send_response(self, response: Dict[str, Any]):
        """发送响应，添加命令ID追踪"""
        try:
            print(json.dumps(response, ensure_ascii=False), flush=True)
        except Exception as e:
            logger.error(f"发送响应失败: {e}")

    def handle_connect(self, data: Dict[str, Any]):
        """处理连接请求，改进错误处理"""
        def connect_async():
            session_id = None
            try:
                session_id = str(uuid.uuid4())[:12]
                command_id = data.get('command_id')
                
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
                    'current_directory': session.current_directory,
                    'command_id': command_id,
                })

            except Exception as e:
                logger.error(f"连接失败: {str(e)}")
                
                # 清理失败的会话
                if session_id:
                    with self.sessions_lock:
                        self.sessions.pop(session_id, None)
                
                self.send_response({
                    'action': 'connect',
                    'success': False,
                    'error': str(e),
                    'command_id': data.get('command_id'),
                })

        # 在新线程中处理连接
        thread = threading.Thread(target=connect_async, daemon=True)
        thread.start()

    def handle_execute(self, data: Dict[str, Any]):
        """处理执行命令请求"""
        session_id = data['session_id']
        command = data['command']
        command_id = data.get('command_id')
        job_id = str(uuid.uuid4())[:8]
        
        def stream_callback(msg: Dict[str, Any]):
            msg['action'] = 'execute_stream'
            msg['session_id'] = session_id
            msg['command_id'] = command_id
            self.send_response(msg)

        with self.sessions_lock:
            session = self.sessions.get(session_id)
            
        if not session:
            self.send_response({
                'action': 'execute_stream',
                'success': False,
                'error': f'会话不存在: {session_id}',
                'session_id': session_id,
                'job_id': job_id,
                'command_id': command_id,
            })
            return

        # 在新线程中执行命令
        thread = threading.Thread(
            target=session.execute_command_stream, 
            args=(command, stream_callback, job_id), 
            daemon=True
        )
        thread.start()

    def handle_disconnect(self, data: Dict[str, Any]):
        """处理断开连接请求"""
        try:
            session_id = data['session_id']
            command_id = data.get('command_id')

            with self.sessions_lock:
                session = self.sessions.pop(session_id, None)

            if session:
                session.close()
                self.send_response({
                    'action': 'disconnect',
                    'success': True,
                    'message': f'会话 {session_id} 已断开',
                    'command_id': command_id,
                })
            else:
                self.send_response({
                    'action': 'disconnect',
                    'success': False,
                    'error': f'会话不存在: {session_id}',
                    'command_id': command_id,
                })

        except Exception as e:
            self.send_response({
                'action': 'disconnect',
                'success': False,
                'error': str(e),
                'command_id': data.get('command_id'),
            })

    def handle_list(self, data: Dict[str, Any]):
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
                        'command_count': session.command_count,
                        'active_commands': len(session.active_commands),
                    })

            self.send_response({
                'action': 'list',
                'success': True,
                'sessions': sessions_info,
                'count': len(sessions_info),
                'command_id': data.get('command_id'),
            })

        except Exception as e:
            self.send_response({
                'action': 'list',
                'success': False,
                'error': str(e),
                'command_id': data.get('command_id'),
            })

    def handle_exit(self, data: Dict[str, Any]):
        """处理退出请求"""
        logger.info("收到退出请求")

        # 关闭清理定时器
        if self._cleanup_timer:
            self._cleanup_timer.cancel()

        # 关闭所有会话
        with self.sessions_lock:
            for session in self.sessions.values():
                try:
                    session.close()
                except Exception as e:
                    logger.warning(f"关闭会话时出错: {e}")
            self.sessions.clear()

        self.running = False
        self.send_response({
            'action': 'exit',
            'success': True,
            'message': '客户端已退出',
            'command_id': data.get('command_id'),
        })

    def run(self):
        """主循环"""
        logger.info("WinRM 客户端启动，等待命令...")

        # 发送启动成功消息
        self.send_response({
            'action': 'ready',
            'success': True,
            'message': 'WinRM daemon ready'
        })

        while self.running:
            try:
                line = sys.stdin.readline()
                if not line:
                    break

                line = line.strip()
                if not line:
                    continue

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
                        'error': f'未知动作: {action}',
                        'command_id': request.get('command_id'),
                    })

            except KeyboardInterrupt:
                logger.info("收到中断信号")
                break
            except Exception as e:
                logger.error(f"处理请求时出错: {str(e)}")
                logger.error(traceback.format_exc())
                self.send_response({
                    'success': False,
                    'error': str(e)
                })

        # 最终清理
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
    try:
        client.run()
    except Exception as e:
        logger.error(f"客户端运行异常: {e}")
        logger.error(traceback.format_exc())
    finally:
        # 确保资源清理
        if hasattr(client, '_cleanup_timer') and client._cleanup_timer:
            client._cleanup_timer.cancel()

if __name__ == '__main__':
    main()
