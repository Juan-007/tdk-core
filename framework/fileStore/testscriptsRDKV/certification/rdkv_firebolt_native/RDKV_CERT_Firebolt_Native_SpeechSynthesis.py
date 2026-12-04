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
##########################################################################

# use tdklib library,which provides a wrapper for tdk testcase script 
import tdklib;
import ast
import os

#Test component to be tested
obj = tdklib.TDKScriptingLibrary("rdkv_firebolt_native","1", standAlone=True);

#IP and Port of device type, No need to change,
#This will be replaced with corresponding DUT Ip and port while executing script
ip = <ipaddress>
port = <port>
obj.configureTestCase(ip,port,'RDKV_CERT_Firebolt_Native_SpeechSynthesis');

#Get the result of connection with test component and DUT
result = obj.getLoadModuleResult();
print("[LIB LOAD STATUS]  :  %s" %result);

if "SUCCESS" in result.upper():
    #Prmitive test case which associated to this Script
    tdkTestObj = obj.createTestStep('is_library_installed');
    tdkTestObj.addParameter("mount_path", "/tmp/mounts/") #Todo : fetch from config file instead of hardcoding
    tdkTestObj.executeTestCase("SUCCESS")
    details = tdkTestObj.getResultDetails()
    print("[TEST EXECUTION DETAILS] : %s" %details)

    if not details:
        print("FAILURE : libFireboltClient.so is not installed in device")
        tdkTestObj.setResultStatus("FAILURE");
        lib_installed = False
    else:
        print("SUCCESS : libFireboltClient.so is found in device")
        lib_installed = True

    app_installed = False
    if lib_installed:
        tdkTestObj = obj.createTestStep('is_app_launched')
        tdkTestObj.executeTestCase("SUCCESS")
        details = tdkTestObj.getResultDetails()
        print("[TEST EXECUTION DETAILS] : %s" %details)

        if not details:
            print("FAILURE : No Application is launched in device")
            print("Unable to obtain FIREBOLT_ENDPOINT without any application launched")
            tdkTestObj.setResultStatus("FAILURE");
            app_installed = False
        else:
            tdkTestObj.setResultStatus("SUCCESS");
            app_installed = True

    binary_executed = False
    if app_installed:
        tdkTestObj = obj.createTestStep('run_firebolt_binary')
        configFileName = "Video_Accelerator.yaml" #Todo : make configuration file runtime
        tdkTestObj.addParameter("config_file", configFileName)
        tdkTestObj.addParameter("module", "SpeechSynthesis")
        tdkTestObj.executeTestCase("SUCCESS")
        details = tdkTestObj.getResultDetails()
        parsed = ast.literal_eval(details)
        script_status = parsed[2]
        print("[TEST EXECUTION RESULT] : %s" %script_status)

        if "SUCCESS" not in script_status:
            print("FAILURE : Binary not executed successfully")
            tdkTestObj.setResultStatus("FAILURE");
        else:
            tdkTestObj.setResultStatus("SUCCESS");
            binary_executed = True

    if binary_executed:
        tdkTestObj = obj.createTestStep('set_result_status')
        tdkTestObj.addParameter("log_data", details)
        tdkTestObj.executeTestCase("SUCCESS")
        details = tdkTestObj.getResultDetails()
        print('#' * 50)
        print("Final Result : %s" %details)
        print('#' * 50)
        tdkTestObj.setResultStatus(details)

obj.unloadModule("rdkv_firebolt_native");
