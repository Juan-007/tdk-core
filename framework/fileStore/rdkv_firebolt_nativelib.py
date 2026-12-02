#!/usr/bin/env python3
"""Helpers to check and run the firebolt-native test app on a device over SSH.

Built on the paramiko helpers in run_device_tests_ssh.py (keep both files in
the same folder).
"""

import argparse
import configparser
import os
import ast
from pathlib import Path
import shlex
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fireboltNativeUtilities import run_firebolt_native_tests_ssh as ssh  

DEFAULT_USER = "root"
DEFAULT_PORT = 22
DEFAULT_BINARY_DIRECTORY = "/opt"
DEFAULT_BINARY = "firebolt-native"

deviceIP = ""
devicePort = ""
deviceName = ""
deviceType = ""
libObj = None

#-------------------------------------------------------------------
# INITIALIZE THE MODULE
# Description  : Initializes the device details used by the Firebolt-native helpers
# Parameters   : libobj - library object containing the device IP and real path
#                port - device port
#                deviceInfo - dictionary containing device name, type, and MAC address
# Return Value : None
#-------------------------------------------------------------------
def init_module (libobj, port, deviceInfo):
    global deviceIP
    global devicePort
    global deviceName
    global deviceType
    global libObj
    deviceIP = libobj.ip;
    devicePort = port
    deviceName = deviceInfo["devicename"]
    deviceType = deviceInfo["boxtype"]
    libObj = libobj
    try:
        deviceMac = deviceInfo["mac"]
    except Exception as e:
        print("\nException Occurred while getting MAC \n")
        print(e)

#-------------------------------------------------------------------
# CREATE SSH CONNECTION PARAMETERS
# Description  : Creates SSH connection parameters for the configured device
# Parameters   : user - SSH user name
#                password - SSH password
#                port - SSH port
# Return Value : SSH connection parameters
#-------------------------------------------------------------------
def _connection(user=DEFAULT_USER, password="", port=DEFAULT_PORT):
    return argparse.Namespace(
        host=deviceIP, user=user, password=password, port=int(port), identity_file=None
    )

#-------------------------------------------------------------------
# VERIFY FIREBOLT TEST APP INSTALLATION
# Description  : Checks whether the Firebolt-native binary exists and is executable
#                on the configured device
# Parameters   : binary_path - path of the Firebolt-native binary on the device
# Return Value : True if the binary is installed and executable, otherwise False
#-------------------------------------------------------------------
def is_firebolt_testapp_installed(binary_path):
    try:
        client = ssh.connect(_connection())
    except Exception:
        return False
    try:
        quoted = shlex.quote(binary_path)
        status, _, _ = ssh.run_remote(client, f"test -f {quoted} && test -x {quoted}")
        return status == 0
    except (OSError, ValueError):
        return False
    finally:
        client.close()


#-------------------------------------------------------------------
# VERIFY FIREBOLT CLIENT LIBRARY INSTALLATION
# Description  : Checks whether libFireboltClient.so is available under
#                the specified mount path on the configured device
# Parameters   : mount_path - directory on the device containing the mounted libraries
# Return Value : True if the library is found, otherwise False
#-------------------------------------------------------------------
def is_library_installed(mount_path):
    try:
        client = ssh.connect(_connection())
    except Exception:
        return False
    try:
        quoted_mount_path = shlex.quote(mount_path)
        command = "cd {} && find . -iname 'libFireboltClient.so'".format(quoted_mount_path)
        status, stdout, _ = ssh.run_remote(client, command)
        return status == 0 and bool(stdout.strip())
    except (OSError, ValueError):
        return False
    finally:
        client.close()


#-------------------------------------------------------------------
# VERIFY FIREBOLT APP LAUNCH STATUS
# Description  : Gets the appId of the first application reported as loaded by AppManager
#                on the configured device
# Parameters   : None
# Return Value : appId if an application is loaded, otherwise None
#-------------------------------------------------------------------
def is_app_launched():
    try:
        client = ssh.connect(_connection())
    except Exception:
        return None
    try:
        return ssh.first_loaded_app(client)
    except (OSError, ValueError):
        return None
    finally:
        client.close()


#-------------------------------------------------------------------
# RUN FIREBOLT-NATIVE TESTS
# Description  : Runs the Firebolt-native test binary with the specified configuration
#                and module on the device
# Parameters   : config_file - path to the test configuration file
#                module - test module name
#                binary - binary name
#                binary_directory - directory containing the binary
#                library_path - device library search path
#                timeout - maximum execution time in seconds
# Return Value : Tuple containing the test results and process return code
#-------------------------------------------------------------------
def run_firebolt_binary(config_file, module,
                        binary=DEFAULT_BINARY,
                        binary_directory=DEFAULT_BINARY_DIRECTORY,
                        library_path="/tmp/mounts", timeout=3600):
    ssh_params = fetch_ssh_params()
    return ssh.run_suite(
        ssh_params, binary, config_file, module,
        binary_directory=binary_directory,
        library_path=library_path,
        timeout=timeout,
    )

def set_result_status(log_data):
    parsed = ast.literal_eval(log_data)
    return parsed[-1]

#-------------------------------------------------------------------
# GET SSH PARAMETERS
# Description  : Reads SSH credentials from the device configuration file
# Parameters   : None
# Return Value : List containing deviceIP, SSH user name, SSH password, and SSH port
#-------------------------------------------------------------------
def fetch_ssh_params():
    global deviceIP, devicePort, deviceName, deviceType, libObj

    configPath = libObj.realpath + "/fileStore/tdkvRDKServiceConfig"
    deviceNameConfigFile = configPath + "/" + deviceName + ".config"
    deviceTypeConfigFile = configPath + "/" + deviceType + ".config"
    if os.path.exists(deviceNameConfigFile):
        deviceConfigFile = deviceNameConfigFile
    elif os.path.exists(deviceTypeConfigFile):
        deviceConfigFile = deviceTypeConfigFile
    else:
        print("FAILURE : No Device config file found : "
              + deviceNameConfigFile + " or " + deviceTypeConfigFile)
        sys.exit(1)

    configParser = configparser.ConfigParser()
    configParser.read(deviceConfigFile)
    values = {}
    for key in ("SSH_USERNAME", "SSH_PASSWORD", "SSH_PORT"):
        try:
            values[key] = configParser.get("device.config", key)
        except (configparser.Error, KeyError) as exc:
            print("Exception occurred while retrieving device configuration : " + str(exc))
            values[key] = ""
        if values[key] == "":
            print("\nERROR: " + key + " not configured in ", deviceConfigFile)
            sys.exit(1)
    return [deviceIP, values["SSH_USERNAME"], values["SSH_PASSWORD"], values["SSH_PORT"]]

if __name__ == "__main__":
    deviceIP = "192.168.162.222"
    print("installed:", is_firebolt_testapp_installed("/opt/firebolt-native"))
    print("library installed:", is_library_installed("/tmp/mounts"))
    print("launched :", is_app_launched())
    run_firebolt_binary("platform.yaml", "Device")
