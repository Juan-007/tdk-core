## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_VideoOutput

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [VideoOutput_resolution](#videooutput_resolution)
   - [VideoOutput_onResolutionChanged](#videooutput_onresolutionchanged)
   - [VideoOutput_hdcp](#videooutput_hdcp)
   - [VideoOutput_onHdcpChanged](#videooutput_onhdcpchanged)
   - [VideoOutput_cecState](#videooutput_cecstate)
   - [VideoOutput_onCecStateChanged](#videooutput_oncecstatechanged)
   - [VideoOutput_refreshRate](#videooutput_refreshrate)
   - [VideoOutput_onRefreshRateChanged](#videooutput_onrefreshratechanged)
   - [VideoOutput_colorDepth](#videooutput_colordepth)
   - [VideoOutput_colorFormat](#videooutput_colorformat)
   - [VideoOutput_colorimetry](#videooutput_colorimetry)
   - [VideoOutput_dynamicRange](#videooutput_dynamicrange)
   - [VideoOutput_quantizationRange](#videooutput_quantizationrange)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::VideoOutput` interface exposes the current video output properties (resolution, HDCP state, CEC state, refresh rate, color depth, color format, colorimetry, dynamic range and quantization range), along with change-event subscriptions for resolution, HDCP, CEC state and refresh rate. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

## Test Cases

<a id="videooutput_resolution"></a>
### TestCase Name
VideoOutput_resolution

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_01

### TestCase Objective
Verify that the video output resolution is returned and that both the width and the height are greater than 0

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get resolution | Invoke `resolution()` on the VideoOutput interface | Verify that the API call succeeds and returns the resolution |
| 3 | Log resolution | Log the returned width and height in the form `<width>x<height>` | Verify that the resolution is logged |
| 4 | Check width | Check the returned width | Verify that the width is greater than 0 |
| 5 | Check height | Check the returned height | Verify that the height is greater than 0 |

---

<a id="videooutput_onresolutionchanged"></a>
### TestCase Name
VideoOutput_onResolutionChanged

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_02

### TestCase Objective
Verify that a listener for the resolution changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnResolutionChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="videooutput_hdcp"></a>
### TestCase Name
VideoOutput_hdcp

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_03

### TestCase Objective
Verify that the HDCP state is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get HDCP state | Invoke `hdcp()` on the VideoOutput interface | Verify that the API call succeeds and returns the HDCP state |
| 3 | Log HDCP state | Log the returned HDCP state as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `Direct`, `Hdcp14`, `Hdcp22` or `None` | Verify that the HDCP state is a recognized value |

---

<a id="videooutput_onhdcpchanged"></a>
### TestCase Name
VideoOutput_onHdcpChanged

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_04

### TestCase Objective
Verify that a listener for the HDCP changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnHdcpChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="videooutput_cecstate"></a>
### TestCase Name
VideoOutput_cecState

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_05

### TestCase Objective
Verify that the CEC state is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get CEC state | Invoke `cecState()` on the VideoOutput interface | Verify that the API call succeeds and returns the CEC state |
| 3 | Log CEC state | Log the returned CEC state as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `Active`, `Inactive` or `Unsupported` | Verify that the CEC state is a recognized value |

---

<a id="videooutput_oncecstatechanged"></a>
### TestCase Name
VideoOutput_onCecStateChanged

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_06

### TestCase Objective
Verify that a listener for the CEC state changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnCecStateChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="videooutput_refreshrate"></a>
### TestCase Name
VideoOutput_refreshRate

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_07

### TestCase Objective
Verify that the refresh rate is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get refresh rate | Invoke `refreshRate()` on the VideoOutput interface | Verify that the API call succeeds and returns the refresh rate |
| 3 | Log refresh rate | Log the returned refresh rate in Hz | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of 0, 23.976, 24, 25, 29.97, 30, 50, 59.94 or 60 | Verify that the refresh rate is a recognized value |

---

<a id="videooutput_onrefreshratechanged"></a>
### TestCase Name
VideoOutput_onRefreshRateChanged

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_08

### TestCase Objective
Verify that a listener for the refresh rate changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnRefreshRateChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="videooutput_colordepth"></a>
### TestCase Name
VideoOutput_colorDepth

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_09

### TestCase Objective
Verify that the color depth is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get color depth | Invoke `colorDepth()` on the VideoOutput interface | Verify that the API call succeeds and returns the color depth |
| 3 | Log color depth | Log the returned color depth in bits | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of 0, 8, 10 or 12 | Verify that the color depth is a recognized value |

---

<a id="videooutput_colorformat"></a>
### TestCase Name
VideoOutput_colorFormat

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_10

### TestCase Objective
Verify that the color format is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get color format | Invoke `colorFormat()` on the VideoOutput interface | Verify that the API call succeeds and returns the color format |
| 3 | Log color format | Log the returned color format as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `None`, `Rgb444`, `Ycbcr420`, `Ycbcr422` or `Ycbcr444` | Verify that the color format is a recognized value |

---

<a id="videooutput_colorimetry"></a>
### TestCase Name
VideoOutput_colorimetry

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_11

### TestCase Objective
Verify that the colorimetry is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get colorimetry | Invoke `colorimetry()` on the VideoOutput interface | Verify that the API call succeeds and returns the colorimetry |
| 3 | Log colorimetry | Log the returned colorimetry as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `Bt2020rgb`, `Bt2020ycc`, `Bt709`, `None` or `Oprgb` | Verify that the colorimetry is a recognized value |

---

<a id="videooutput_dynamicrange"></a>
### TestCase Name
VideoOutput_dynamicRange

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_12

### TestCase Objective
Verify that the dynamic range is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get dynamic range | Invoke `dynamicRange()` on the VideoOutput interface | Verify that the API call succeeds and returns the dynamic range |
| 3 | Log dynamic range | Log the returned dynamic range as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `DolbyVision`, `Hdr10`, `Hdr10plus`, `Hlg`, `None` or `Sdr` | Verify that the dynamic range is a recognized value |

---

<a id="videooutput_quantizationrange"></a>
### TestCase Name
VideoOutput_quantizationRange

### TestCase ID
FIREBOLT_NATIVE_VIDEOOUTPUT_13

### TestCase Objective
Verify that the quantization range is returned and is a recognized value

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt VideoOutput interface | Verify that the interface is created successfully |
| 2 | Get quantization range | Invoke `quantizationRange()` on the VideoOutput interface | Verify that the API call succeeds and returns the quantization range |
| 3 | Log quantization range | Log the returned quantization range as text | Verify that the value is logged |
| 4 | Check value is a recognized value | Check that the returned value is one of `Full`, `Limited` or `None` | Verify that the quantization range is a recognized value |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 5 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
