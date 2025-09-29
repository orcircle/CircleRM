#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
CircleRM Python Environment Setup Script

This script sets up the Python environment for the CircleRM project.
It checks Python version, creates virtual environment, and installs dependencies.
"""

import sys
import os
import subprocess
import platform

def check_python_version():
    """Check if Python version is compatible (3.7+)"""
    version = sys.version_info
    if version.major < 3 or (version.major == 3 and version.minor < 7):
        print("Error: Python 3.7+ required, but found Python {}.{}.{}".format(
            version.major, version.minor, version.micro))
        print("Please install Python 3.7 or higher from https://python.org")
        return False
    
    print("Python {}.{}.{} is compatible".format(
        version.major, version.minor, version.micro))
    return True

def create_virtual_environment():
    """Create virtual environment if it doesn't exist"""
    venv_path = "venv"
    
    if os.path.exists(venv_path):
        print("Virtual environment already exists at {}".format(venv_path))
        return True
    
    print("Creating virtual environment at {}...".format(venv_path))
    try:
        subprocess.run([sys.executable, "-m", "venv", venv_path], check=True)
        print("Virtual environment created successfully")
        return True
    except subprocess.CalledProcessError as e:
        print("Failed to create virtual environment: {}".format(e))
        return False

def get_activate_script():
    """Get the activation script path based on platform"""
    if platform.system() == "Windows":
        return os.path.join("venv", "Scripts", "activate.bat")
    else:
        return os.path.join("venv", "bin", "activate")

def install_dependencies():
    """Install Python dependencies"""
    print("Installing dependencies...")
    
    # Get the pip executable from virtual environment
    if platform.system() == "Windows":
        pip_path = os.path.join("venv", "Scripts", "pip.exe")
    else:
        pip_path = os.path.join("venv", "bin", "pip")
    
    try:
        subprocess.run([pip_path, "install", "-r", "requirements.txt"], check=True)
        print("Dependencies installed successfully")
        return True
    except subprocess.CalledProcessError as e:
        print("Failed to install dependencies: {}".format(e))
        return False

def main():
    """Main setup function"""
    print("CircleRM Python Environment Setup")
    print("=" * 50)
    
    # Check Python version
    if not check_python_version():
        sys.exit(1)
    
    # Create virtual environment
    if not create_virtual_environment():
        sys.exit(1)
    
    # Install dependencies
    if not install_dependencies():
        sys.exit(1)
    
    # Show next steps
    activate_script = get_activate_script()
    print("\nSetup completed successfully!")
    print("\nNext steps:")
    print("1. Activate virtual environment:")
    if platform.system() == "Windows":
        print("   {}".format(activate_script))
    else:
        print("   source {}".format(activate_script))
    print("2. Test the setup:")
    print("   python winrm_client.py --help")
    print("\nFor development, always activate the virtual environment first!")

if __name__ == "__main__":
    main() 