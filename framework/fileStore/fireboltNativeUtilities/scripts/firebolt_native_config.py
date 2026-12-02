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
# Settings for run_firebolt_native_tests_ssh.py. Command-line arguments override these.
# Leave a value empty ("") or None to use the script's built-in default.

# Device hostname or IP (or pass --host).
host = ""

# SSH login.
user = "root"
port = 22
password = ""

# Device directory that contains firebolt-native.
binary_directory = "/opt"

# Device mount root. The script asks AppManager.getLoadedApps for the first
# loaded app and appends <library_path>/<appId>/rootfs/usr/lib to
# LD_LIBRARY_PATH, e.g. /tmp/mounts/com.rdkcentral.refui/rootfs/usr/lib.
library_path = "/tmp/mounts"
