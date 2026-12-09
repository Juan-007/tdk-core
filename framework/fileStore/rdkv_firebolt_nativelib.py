#!/usr/bin/env python3
##########################################################################
# If not stated otherwise in this file or this component's Licenses.txt
# file the following copyright and licenses apply:
#
# Copyright 2026 RDK Management
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#########################################################################
"""Helpers to check and run the firebolt-native test app on a device over SSH."""

import argparse
import configparser
import os
import ast
from pathlib import Path
import shlex
import sys
import yaml

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fireboltNativeUtilities.scripts import run_firebolt_native_tests_ssh as ssh  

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
def _connection(user, password, port):
    return argparse.Namespace(
        host=deviceIP, user=user, password=password, port=int(port), identity_file=None
    )

#------------------------------------------------------------------------------
# Function    : _lookup_yaml_key
# Purpose     : Look up a key inside a YAML module section. The section can be
#               a mapping (key: value) or a list of single-key mappings
#               (- key: value).
# Parameters  :
#   moduleData - Parsed YAML content of the module (dict or list of dicts)
#   key        - Name of the key to look up
# Return      : Value of the key (str, int, list or dict, as in the YAML file)
# Raises      : KeyError if the key is not found in the module
#------------------------------------------------------------------------------
def _lookup_yaml_key(moduleData, key):
    # Module can be a mapping or a list of single-key mappings
    if isinstance(moduleData, dict):
        if key in moduleData:
            return moduleData[key]
    elif isinstance(moduleData, list):
        for item in moduleData:
            if isinstance(item, dict) and key in item:
                return item[key]
    raise KeyError(key)

#------------------------------------------------------------------------------
# Function    : _module_to_dict
# Purpose     : Convert a YAML module section into a single dict. The section
#               can be a mapping (key: value) or a list of single-key mappings
#               (- key: value).
# Parameters  :
#   moduleData - Parsed YAML content of the module (dict or list of dicts)
# Return      : Dict of all keys and values in the module
#------------------------------------------------------------------------------
def _module_to_dict(moduleData):
    if isinstance(moduleData, dict):
        return dict(moduleData)
    result = {}
    if isinstance(moduleData, list):
        for item in moduleData:
            if isinstance(item, dict):
                result.update(item)
    return result

#-------------------------------------------------------------------
# VERIFY FIREBOLT TEST APP INSTALLATION
# Description  : Checks whether the Firebolt-native binary exists and is executable
#                on the configured device
# Parameters   : binary_path - path of the Firebolt-native binary on the device
# Return Value : True if the binary is installed and executable, otherwise False
#-------------------------------------------------------------------
def is_firebolt_testapp_installed(binary_path="/opt", username="root", password="", sshport=22):
    try:
        client = ssh.connect(_connection(username, password, sshport))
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
def is_library_installed(mount_path, username="root", password="", sshport=22):
    try:
        client = ssh.connect(_connection(username, password, sshport))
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
def is_app_launched(username="root", password="", sshport=22):
    try:
        client = ssh.connect(_connection(username, password, sshport))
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
#                binary_directory - directory containing the binary
#                library_path - device library search path
#                timeout - maximum execution time in seconds
# Return Value : Tuple containing the test results and process return code
#-------------------------------------------------------------------
def run_firebolt_binary(config_file, module,
                        binary_directory="/opt",
                        library_path="/tmp/mounts", timeout=3600):
    ssh_params = fetch_ssh_params()
    return ssh.run_suite(
        ssh_params, DEFAULT_BINARY, config_file, module,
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
    global deviceIP
    deviceConfigFile = ""
    configPath = libObj.realpath  + "/" + "fileStore/tdkvFireboltConfig"
    deviceNameConfigFile = configPath + "/" + deviceName + ".yaml"
    deviceTypeConfigFile = configPath + "/" + deviceType + ".yaml"

    # Key names inside device_credentials (adjust to match your YAML)
    sshKeys = ["username", "password", "ssh_port"]

    # Check whether device / platform config files are present
    if os.path.exists(deviceNameConfigFile):
        deviceConfigFile = deviceNameConfigFile
    elif os.path.exists(deviceTypeConfigFile):
        deviceConfigFile = deviceTypeConfigFile
    else:
        output = "FAILURE : No Device config file found : " + deviceNameConfigFile + " or " + deviceTypeConfigFile
        print(output)
        return output

    try:
        with open(deviceConfigFile, "r") as f:
            data = yaml.safe_load(f) or {}

        if "device_credentials" not in data:
            output = "FAILURE : Module not found: device_credentials"
            print(output)
            return output

        # Works for both "key: value" and "- key: value" layouts
        credentials = _module_to_dict(data["device_credentials"])

        missing = [k for k in sshKeys if k not in credentials]
        if missing:
            output = "FAILURE : Key(s) not found in device_credentials: " + ", ".join(missing)
            print(output)
            return output

        return [deviceIP] + [credentials[k] for k in sshKeys]

    except Exception as e:
        output = "FAILURE : Exception Occurred: [" + inspect.stack()[0][3] + "] " + str(e)
        print(output)
        return output

#------------------------------------------------------------------------------
# Function    : rdkv_firebolt_getDeviceConfig
# Purpose     : Read values from the device/platform YAML config file under
#               <basePath>/fileStore/tdkvFireboltConfig.
#               Looks for <deviceName>.yaml first, then <deviceType>.yaml
#               (e.g. Video_Accelerator.yaml).
# Parameters  :
#   configModule - Top-level YAML section to read from (e.g. "framework")
#   configKey    - Optional. Either a single key name, a JSON list of key
#                  names, or empty/omitted to get the whole module as a dict
# Globals     :
#   deviceName   - Device name used to pick <deviceName>.yaml
#   deviceType   - Device type used to pick <deviceType>.yaml (fallback)
# Return      : Tuple (output, configFileName)
#   output         - No key     : dict of everything in the module
#                    Single key : value of the key (native YAML type)
#                    Key list   : dict of {key: value}; a missing key gets
#                                 "FAILURE : Key not found: <key>"
#                    On error   : string starting with "FAILURE : ..."
#   configFileName - Name of the YAML file used (e.g. "Video_Accelerator.yaml"),
#                    or "" if no config file was found
# Example     :
#   rdkv_firebolt_getDeviceConfig(basePath, "framework")
#       -> ({"package_mount_path": "/tmp/mounts/", "binary_installed_path": "/opt"},
#           "Video_Accelerator.yaml")
#   rdkv_firebolt_getDeviceConfig(basePath, "framework", "package_mount_path")
#       -> ("/tmp/mounts/", "Video_Accelerator.yaml")
#------------------------------------------------------------------------------
def rdkv_firebolt_getDeviceConfig(configModule, configKey=""):
    print("Yet to be implemented")
    return "yet to be done"

#------------------------------------------------------------------------------
# Function    : copy_config_file
# Purpose     : Copy a file to the device over SCP using paramiko.
# Parameters  :
#   filename              - Local file to copy
#   username              - Device login user (e.g. "root")
#   password              - Device login password
#   binary_installed_path - Destination path on the device
#   sshport               - SSH port on the device
# Globals     :
#   deviceIP              - Device IP address
# Return      : "SUCCESS" or a string starting with "FAILURE : ..."
#------------------------------------------------------------------------------
def copy_config_file(filename, username, password, binary_installed_path, sshport):
    # Todo: Add function to copy config file into device before triggering execution
    print("Yet to be implemented")
    return "not yet done"
