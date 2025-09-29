# CircleRM - Circle Remote Management

CircleRM is a Flutter-based remote management application that provides secure Windows Remote Management (WinRM) capabilities with a modern, user-friendly interface.

## Features

- **Secure Remote Management**: Connect to Windows machines using WinRM protocol
- **Persistent Sessions**: Maintain session state across multiple commands using pypsrp
- **Multiple Connections**: Manage multiple remote sessions simultaneously
- **Cross-Platform**: Built with Flutter for Windows, macOS, and Linux
- **Secure Credential Storage**: Encrypted storage for connection credentials
- **Session History**: Track and replay previous commands

## Architecture

CircleRM uses a hybrid architecture:
- **Frontend**: Flutter/Dart for cross-platform UI
- **Backend**: Python-based WinRM client using pypsrp library

### Key Components

1. **Flutter Application** (`lib/`)
   - Modern Material Design UI
   - Session management interface
   - Secure credential handling

2. **Python WinRM Client** (`python/`)
   - Based on pypsrp for true persistent PowerShell sessions
   - Maintains session state (directory, variables, etc.)
   - Supports multiple concurrent connections

## WinRM Implementation

CircleRM now uses **pypsrp** (Python PowerShell Remoting Protocol) instead of pywinrm for proper persistent session support:

```python
from pypsrp.wsman import WSMan
from pypsrp.powershell import PowerShell, RunspacePool

# Create persistent connection
wsman = WSMan(server, username, password, auth="ntlm", ssl=False)

# RunspacePool maintains session state
with RunspacePool(wsman) as pool:
    # All commands execute in the same session
    ps = PowerShell(pool)
    ps.add_script("cd C:\\temp")
    ps.invoke()
    
    # Next command runs in C:\temp
    ps = PowerShell(pool)
    ps.add_script("dir")
    ps.invoke()
```

## Installation

### Prerequisites

- Flutter SDK (3.0 or higher)
- Python 3.8 or higher
- pip package manager

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/circle_rm.git
   cd circle_rm
   ```

2. Install Python dependencies:
   ```bash
   cd python
   pip install -r requirements.txt
   ```

3. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```

4. Run the application:
   ```bash
   flutter run
   ```

## Usage

### Command Line Interface

```bash
# Connect to a remote host
python python/winrm_client.py --action connect --host server --username user --password pass

# Execute a command
python python/winrm_client.py --action execute --session-id xxx --command "Get-Process"

# Disconnect
python python/winrm_client.py --action disconnect --session-id xxx
```

### Interactive Session

```bash
python test_pypsrp_interactive.py
```

## Testing

Run the test suite:
```bash
# Dart tests
flutter test

# Python tests
python test_pypsrp_simple.py
```

## Documentation

- [Architecture Overview](docs/architecture.md)
- [API Documentation](docs/api.md)
- [Development Guide](docs/development.md)
- [Deployment Guide](docs/deployment.md)
- [pypsrp Implementation Details](docs/pypsrp_implementation.md)

## Security Considerations

- Credentials are encrypted at rest
- WinRM connections use NTLM authentication
- SSL/TLS support for encrypted transport
- No credentials stored in logs or session files

## Contributing

Please read our contributing guidelines before submitting pull requests.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Flutter team for the excellent cross-platform framework
- pypsrp developers for the robust PowerShell remoting library
- Microsoft for the WinRM protocol
