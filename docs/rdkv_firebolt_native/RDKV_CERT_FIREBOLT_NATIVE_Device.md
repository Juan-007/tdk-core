## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Device

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Device_uid](#device_uid)
   - [Device_deviceClass](#device_deviceclass)
   - [Device_uptime](#device_uptime)
   - [Device_timeInActiveState](#device_timeinactivestate)
   - [Device_chipsetId](#device_chipsetid)
   - [Device_hdr](#device_hdr)
   - [Device_onHdrChanged](#device_onhdrchanged)
   - [Device_dolbyAtmosExperienceAvailable](#device_dolbyatmosexperienceavailable)
   - [Device_onDolbyAtmosExperienceAvailableChanged](#device_ondolbyatmosexperienceavailablechanged)
   - [Device_osName](#device_osname)
   - [Device_osVersion](#device_osversion)
   - [Device_firmware](#device_firmware)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Device` interface exposes the device UID, class, uptime, time in active state, chipset ID, HDR support, Dolby Atmos availability, OS name and version and firmware, along with change-event subscriptions. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

## Plugin Pre-conditions

### Plugin Pre-condition 1: Verify_Firebolt_Native_Binary_Installed

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Check binary | Check that `firebolt-native` exists and is executable at the configured `binary_installed_path` (default `/opt/firebolt-native`) | Verify that the binary exists and has execute permission |

### Plugin Pre-condition 2: Verify_Firebolt_Client_Library_Installed

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Locate library | Find `libFireboltClient.so.0` under `package_mount_path` (default `/tmp/mounts`) and add its directory to `LD_LIBRARY_PATH` | Verify that the shared library is available through `LD_LIBRARY_PATH` |

### Plugin Pre-condition 3: Verify_App_Launched

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Check loaded apps | Get loaded apps from AppManager<br>`curl -s --max-time 5 -d '{"jsonrpc": "2.0", "id": 7, "method": "org.rdk.AppManager.getLoadedApps"}' http://127.0.0.1:9998/jsonrpc` | Verify that at least one `appId` is returned |

### Plugin Pre-condition 4: Sanity_Connect_To_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Connect and disconnect | Connect to the Firebolt endpoint using `FIREBOLT_ENDPOINT` when set, otherwise `ws://127.0.0.1:<firebolt port, default 3473>/?session=<appInstanceId>`, then disconnect | Verify that the sanity test reports `SANITY - SUCCESS` and the disconnect completes cleanly |

### Plugin Pre-condition 5: Configure_Yaml_Parameters

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Configure `deviceDetails.deviceClass` | Set to `STB`, `OTT` or `TV`. It is compared with the device class returned by the API (letter case ignored); if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 2 | Configure `deviceDetails.chipsetId` | Set to the expected chipset ID. It is compared exactly with the chipset ID returned by the API; if unset or empty, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 3 | Configure `deviceDetails.hdr10` | Set to `true` or `false`. It is compared with the HDR10 support returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 4 | Configure `deviceDetails.hdr10Plus` | Set to `true` or `false`. It is compared with the HDR10 Plus support returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 5 | Configure `deviceDetails.dolbyVision` | Set to `true` or `false`. It is compared with the Dolby Vision support returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 6 | Configure `deviceDetails.hlg` | Set to `true` or `false`. It is compared with the HLG support returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 7 | Configure `deviceDetails.dolbyAtmosExperienceAvailable` | Set to `true` or `false`. It is compared with the Dolby Atmos availability returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 8 | Configure `deviceDetails.osName` | Set to the expected OS name. It is compared exactly with the OS name returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 9 | Configure `deviceDetails.osVersion` | Set to the expected OS version. It is compared exactly with the OS version returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |

## Test Cases

<a id="device_uid"></a>
### TestCase Name
Device_uid

### TestCase ID
FIREBOLT_NATIVE_DEVICE_01

### TestCase Objective
Verify that the device UID is a valid UUID and does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get UID | Invoke `uid()` on the Device interface | Verify that the API call succeeds and returns the UID |
| 3 | Log UID | Log the returned UID | Verify that the value is logged |
| 4 | Check UID is not empty | Check that the returned UID is not an empty string | Verify that the UID is not empty |
| 5 | Check UID format | Check that the UID is a canonical UUID (8-4-4-4-12 hexadecimal digits separated by hyphens) | Verify that the UID is a valid UUID |
| 6 | Get UID again | Invoke `uid()` a second time | Verify that the API call succeeds |
| 7 | Compare values | Compare the second UID with the first | Verify that both reads return the same UID |

---

<a id="device_deviceclass"></a>
### TestCase Name
Device_deviceClass

### TestCase ID
FIREBOLT_NATIVE_DEVICE_02

### TestCase Objective
Verify that the device class is a recognized value and matches the configured device class

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get device class | Invoke `deviceClass()` on the Device interface | Verify that the API call succeeds and returns the device class |
| 3 | Log device class | Log the returned device class as `STB`, `OTT` or `TV` | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned device class is one of `STB`, `OTT` or `TV` | Verify that the device class is `STB`, `OTT` or `TV` |
| 5 | Compare with configuration | If `deviceDetails.deviceClass` is set in the YAML, compare the device class text with it ignoring letter case; if it is not set, skip the comparison and log that it was skipped | Verify that the device class matches the configured `deviceDetails.deviceClass` value when it is set |

---

<a id="device_uptime"></a>
### TestCase Name
Device_uptime

### TestCase ID
FIREBOLT_NATIVE_DEVICE_03

### TestCase Objective
Verify that the device uptime can be read and is greater than 0

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get uptime | Invoke `uptime()` on the Device interface | Verify that the API call succeeds and returns the uptime in seconds |
| 3 | Log uptime | Log the returned uptime in seconds | Verify that the value is logged |
| 4 | Check uptime is positive | Check the returned uptime value | Verify that the uptime is greater than 0 |

---

<a id="device_timeinactivestate"></a>
### TestCase Name
Device_timeInActiveState

### TestCase ID
FIREBOLT_NATIVE_DEVICE_04

### TestCase Objective
Verify that the time spent in the active state can be read

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get time in active state | Invoke `timeInActiveState()` on the Device interface | Verify that the API call succeeds and returns the time in seconds |
| 3 | Log time in active state | Log the returned time in seconds. A value of 0 is accepted because a freshly booted device may report 0 | Verify that the value is logged |

---

<a id="device_chipsetid"></a>
### TestCase Name
Device_chipsetId

### TestCase ID
FIREBOLT_NATIVE_DEVICE_05

### TestCase Objective
Verify that the chipset ID is returned, is not empty and matches the configured chipset ID

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get chipset ID | Invoke `chipsetId()` on the Device interface | Verify that the API call succeeds and returns the chipset ID |
| 3 | Log chipset ID | Log the returned chipset ID | Verify that the value is logged |
| 4 | Check chipset ID is not empty | Check that the returned chipset ID is not an empty string | Verify that the value is not empty |
| 5 | Compare with configuration | If `deviceDetails.chipsetId` is set in the YAML, compare the returned value with it; if it is not set, skip the comparison and log that it was skipped | Verify that the returned value matches the configured `deviceDetails.chipsetId` value when it is set |

---

<a id="device_hdr"></a>
### TestCase Name
Device_hdr

### TestCase ID
FIREBOLT_NATIVE_DEVICE_06

### TestCase Objective
Verify that the supported HDR formats are returned and match the configured values

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get HDR formats | Invoke `hdr()` on the Device interface | Verify that the API call succeeds and returns the HDR format support |
| 3 | Log HDR10 | Log whether HDR10 is supported | Verify that the value is logged |
| 4 | Log HDR10 Plus | Log whether HDR10 Plus is supported | Verify that the value is logged |
| 5 | Log Dolby Vision | Log whether Dolby Vision is supported | Verify that the value is logged |
| 6 | Log HLG | Log whether HLG is supported | Verify that the value is logged |
| 7 | Compare HDR10 with configuration | If `deviceDetails.hdr10` is set in the YAML (true/false, yes/no or 1/0), compare the HDR10 value with it; an invalid YAML value is treated as a mismatch; if it is not set, skip the comparison and log that it was skipped | Verify that the HDR10 value matches the configured `deviceDetails.hdr10` value when it is set |
| 8 | Compare HDR10 Plus with configuration | Same comparison for HDR10 Plus using `deviceDetails.hdr10Plus` | Verify that the HDR10 Plus value matches the configured `deviceDetails.hdr10Plus` value when it is set |
| 9 | Compare Dolby Vision with configuration | Same comparison for Dolby Vision using `deviceDetails.dolbyVision` | Verify that the Dolby Vision value matches the configured `deviceDetails.dolbyVision` value when it is set |
| 10 | Compare HLG with configuration | Same comparison for HLG using `deviceDetails.hlg` | Verify that the HLG value matches the configured `deviceDetails.hlg` value when it is set |

---

<a id="device_onhdrchanged"></a>
### TestCase Name
Device_onHdrChanged

### TestCase ID
FIREBOLT_NATIVE_DEVICE_07

### TestCase Objective
Verify that a listener for the HDR changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnHdrChanged()` with a callback (a `HDRFormat` argument) that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="device_dolbyatmosexperienceavailable"></a>
### TestCase Name
Device_dolbyAtmosExperienceAvailable

### TestCase ID
FIREBOLT_NATIVE_DEVICE_08

### TestCase Objective
Verify that the Dolby Atmos experience availability is returned and matches the configured value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get Dolby Atmos availability | Invoke `dolbyAtmosExperienceAvailable()` on the Device interface | Verify that the API call succeeds and returns the availability |
| 3 | Log availability | Log the returned availability | Verify that the value is logged |
| 4 | Compare with configuration | If `deviceDetails.dolbyAtmosExperienceAvailable` is set in the YAML (true/false, yes/no or 1/0), compare the returned value with it; if it is not set, skip the comparison and log that it was skipped | Verify that the returned value matches the configured `deviceDetails.dolbyAtmosExperienceAvailable` value when it is set |

---

<a id="device_ondolbyatmosexperienceavailablechanged"></a>
### TestCase Name
Device_onDolbyAtmosExperienceAvailableChanged

### TestCase ID
FIREBOLT_NATIVE_DEVICE_09

### TestCase Objective
Verify that a listener for the Dolby Atmos experience availability changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnDolbyAtmosExperienceAvailableChanged()` with a callback (a boolean argument) that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="device_osname"></a>
### TestCase Name
Device_osName

### TestCase ID
FIREBOLT_NATIVE_DEVICE_10

### TestCase Objective
Verify that the OS name is returned, is not empty and matches the configured OS name

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get OS name | Invoke `osName()` on the Device interface | Verify that the API call succeeds and returns the OS name |
| 3 | Log OS name | Log the returned OS name | Verify that the value is logged |
| 4 | Check OS name is not empty | Check that the returned OS name is not an empty string | Verify that the value is not empty |
| 5 | Compare with configuration | If `deviceDetails.osName` is set in the YAML, compare the returned value with it; if it is not set, skip the comparison and log that it was skipped | Verify that the returned value matches the configured `deviceDetails.osName` value when it is set |

---

<a id="device_osversion"></a>
### TestCase Name
Device_osVersion

### TestCase ID
FIREBOLT_NATIVE_DEVICE_11

### TestCase Objective
Verify that the OS version is returned, is not empty and matches the configured OS version

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get OS version | Invoke `osVersion()` on the Device interface | Verify that the API call succeeds and returns the OS version |
| 3 | Log OS version | Log the returned OS version | Verify that the value is logged |
| 4 | Check OS version is not empty | Check that the returned OS version is not an empty string | Verify that the value is not empty |
| 5 | Compare with configuration | If `deviceDetails.osVersion` is set in the YAML, compare the returned value with it; if it is not set, skip the comparison and log that it was skipped | Verify that the returned value matches the configured `deviceDetails.osVersion` value when it is set |

---

<a id="device_firmware"></a>
### TestCase Name
Device_firmware

### TestCase ID
FIREBOLT_NATIVE_DEVICE_12

### TestCase Objective
Verify that the firmware identifier is returned, is not empty and matches the image name in /version.txt

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Device interface | Verify that the interface is created successfully |
| 2 | Get firmware | Invoke `firmware()` on the Device interface | Verify that the API call succeeds and returns the firmware identifier |
| 3 | Log firmware | Log the returned firmware identifier | Verify that the value is logged |
| 4 | Check firmware is not empty | Check that the returned firmware identifier is not an empty string | Verify that the value is not empty |
| 5 | Read image name | Read the `imagename:` entry from `/version.txt` on the device. If the file or entry is not found, skip the next step and log that it was skipped | Verify that the image name is read when `/version.txt` contains it |
| 6 | Compare with image name | Compare the returned firmware identifier with the image name | Verify that the firmware identifier equals the image name in `/version.txt` when it is available |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 6 mins

**Priority** : High

**Release Version** : M155
