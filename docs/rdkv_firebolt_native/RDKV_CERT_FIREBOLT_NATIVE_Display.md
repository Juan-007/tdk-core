## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Display

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Display_maxResolution](#display_maxresolution)
   - [Display_edid](#display_edid)
   - [Display_size](#display_size)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Display` interface exposes the maximum display resolution, the EDID and the physical display size. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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
| 1 | Configure `framework.configValidation` | Set to `true` to compare the API values with the YAML values instead of the EDID. For any other value or if unset, the EDID is used for the cross-check | Verify that the value is correctly configured in the YAML file |
| 2 | Configure `display.maxResolution` | Used only when `framework.configValidation` is `true`. Set to `<width>x<height>` (for example `1920x1080`); it is compared exactly with the maximum resolution returned by the API | Verify that the value is correctly configured in the YAML file |
| 3 | Configure `display.size` | Used only when `framework.configValidation` is `true`. Set to `<width>x<height>` in centimeters; it is compared exactly with the display size returned by the API. If it is empty while validation is enabled, the comparison fails | Verify that the value is correctly configured in the YAML file |

## Test Cases

<a id="display_maxresolution"></a>
### TestCase Name
Display_maxResolution

### TestCase ID
FIREBOLT_NATIVE_DISPLAY_01

### TestCase Objective
Verify that the maximum display resolution is returned with positive dimensions and matches the configuration or the EDID

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Display interface | Verify that the interface is created successfully |
| 2 | Get maximum resolution | Invoke `maxResolution()` on the Display interface | Verify that the API call succeeds and returns the maximum resolution |
| 3 | Log maximum resolution | Log the returned width and height as `<width>x<height>` | Verify that the value is logged |
| 4 | Check width is positive | Check the returned width | Verify that the width is greater than 0 |
| 5 | Check height is positive | Check the returned height | Verify that the height is greater than 0 |
| 6 | Compare with configuration | If `framework.configValidation` is set to `true` in the YAML, compare the returned `<width>x<height>` text with `display.maxResolution`, then end the test without the EDID steps below | Verify that the maximum resolution matches the configured `display.maxResolution` value when configuration validation is enabled |
| 7 | Get EDID | When configuration validation is not enabled, invoke `edid()` and, if it succeeds, decode the base64 data and work out the highest resolution advertised by the detailed timings and the CTA video data blocks. A failure of this call is not itself checked | Verify that the EDID maximum resolution is determined |
| 8 | Log EDID maximum resolution | Log the highest resolution advertised by the EDID as `<width>x<height>` | Verify that the value is logged |
| 9 | Compare with EDID | Compare the API width and height with the EDID maximum resolution (the device may output less than the display supports, never more) | Verify that the API width and height are not greater than the EDID maximum resolution |

---

<a id="display_edid"></a>
### TestCase Name
Display_edid

### TestCase ID
FIREBOLT_NATIVE_DISPLAY_02

### TestCase Objective
Verify that the EDID is returned and is a valid EDID structure

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Display interface | Verify that the interface is created successfully |
| 2 | Get EDID | Invoke `edid()` on the Display interface | Verify that the API call succeeds and returns the base64 encoded EDID |
| 3 | Check EDID is not empty | Check that the returned string is not empty. If it is empty the remaining steps are not run | Verify that the EDID is not empty |
| 4 | Decode EDID | Decode the base64 string into raw bytes and log the number of bytes | Verify that the EDID size is logged |
| 5 | Check EDID size | Check that the size is at least 128 bytes and a multiple of 128. If it is not, the remaining steps are not run | Verify that the EDID size is a multiple of 128 bytes |
| 6 | Check EDID header | Check that the first 8 bytes are `00 FF FF FF FF FF FF 00` | Verify that the EDID header is valid |
| 7 | Check extension count | Check that byte 126 equals the number of 128-byte blocks minus 1 | Verify that the extension block count matches the EDID size |
| 8 | Check block checksums | Loop over every 128-byte block (block 0 to the last block) and check that the sum of its 128 bytes is 0 modulo 256 | Verify that the checksum of every block is valid |

---

<a id="display_size"></a>
### TestCase Name
Display_size

### TestCase ID
FIREBOLT_NATIVE_DISPLAY_03

### TestCase Objective
Verify that the physical display size is returned with positive dimensions and matches the configuration or the EDID

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Display interface | Verify that the interface is created successfully |
| 2 | Get display size | Invoke `size()` on the Display interface | Verify that the API call succeeds and returns the display size in centimeters |
| 3 | Log display size | Log the returned width and height as `<width>x<height> cm` | Verify that the value is logged |
| 4 | Check width is positive | Check the returned width (0 means no display is connected over HDMI) | Verify that the width is greater than 0 |
| 5 | Check height is positive | Check the returned height (0 means no display is connected over HDMI) | Verify that the height is greater than 0 |
| 6 | Get EDID | If width and height are both positive, invoke `edid()` and, if it succeeds, decode the base64 data. If either dimension is 0 the test ends here and a failure of this call is not itself checked | Verify that the EDID is read when it is available |
| 7 | Compare with configuration | If `framework.configValidation` is set to `true` in the YAML, compare the returned `<width>x<height>` text with `display.size`, then end the test without the EDID steps below | Verify that the size matches the configured `display.size` value when configuration validation is enabled |
| 8 | Get EDID physical size | When configuration validation is not enabled, take the width (byte 21) and height (byte 22) in centimeters from the EDID; both are taken as 0 if the EDID is shorter than 128 bytes | Verify that the EDID size is determined |
| 9 | Log EDID size | Log the EDID width and height as `<width>x<height> cm` | Verify that the value is logged |
| 10 | Log EDID diagonal | Calculate the diagonal in inches from the EDID size, round it to a whole number and log it | Verify that the value is logged |
| 11 | Compare with EDID size | Compare the API width and height with the EDID width and height | Verify that the API size equals the EDID size |
| 12 | Check known TV size | Compare the EDID size with the nominal sizes of 43, 55, 65, 75, 85 and 97 inch TVs with a tolerance of 2 cm for each dimension | Verify that the size matches a known TV size |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 2 mins

**Priority** : High

**Release Version** : M155
