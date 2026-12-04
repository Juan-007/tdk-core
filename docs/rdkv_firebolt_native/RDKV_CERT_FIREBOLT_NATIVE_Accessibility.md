## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Accessibility

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Accessibility_audioDescription](#accessibility_audiodescription)
   - [Accessibility_onAudioDescriptionChanged](#accessibility_onaudiodescriptionchanged)
   - [Accessibility_closedCaptionsSettings](#accessibility_closedcaptionssettings)
   - [Accessibility_onClosedCaptionsSettingsChanged](#accessibility_onclosedcaptionssettingschanged)
   - [Accessibility_highContrastUI](#accessibility_highcontrastui)
   - [Accessibility_onHighContrastUIChanged](#accessibility_onhighcontrastuichanged)
   - [Accessibility_voiceGuidanceSettings](#accessibility_voiceguidancesettings)
   - [Accessibility_onVoiceGuidanceSettingsChanged](#accessibility_onvoiceguidancesettingschanged)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Accessibility` interface exposes audio description, closed-caption settings, high-contrast UI and voice-guidance settings, along with change-event subscriptions. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

<a id="accessibility_audiodescription"></a>
### TestCase Name
Accessibility_audioDescription

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_01

### TestCase Objective
Verify that audio description can be read and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Get audio description | Invoke `audioDescription()` on the Accessibility interface | Verify that the API call succeeds and returns the audio description setting |
| 3 | Log audio description | Log the returned setting as `on` or `off` | Verify that the value is logged |
| 4 | Get audio description again | Invoke `audioDescription()` a second time | Verify that the API call succeeds |
| 5 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="accessibility_onaudiodescriptionchanged"></a>
### TestCase Name
Accessibility_onAudioDescriptionChanged

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_02

### TestCase Objective
Verify that a listener for the audio description changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnAudioDescriptionChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="accessibility_closedcaptionssettings"></a>
### TestCase Name
Accessibility_closedCaptionsSettings

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_03

### TestCase Objective
Verify that closed-caption settings are returned, the preferred languages are valid, and the settings do not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Get closed captions settings | Invoke `closedCaptionsSettings()` on the Accessibility interface | Verify that the API call succeeds and returns the closed captions settings |
| 3 | Log enabled state | Log whether closed captions are `on` or `off` | Verify that the enabled state is logged |
| 4 | Log preferred languages | Log the preferred languages as a comma-separated list, or `(none)` if the list is empty | Verify that the preferred languages are logged |
| 5 | Check languages are not empty | Go through each preferred language entry and check that it is not an empty string | Verify that no preferred language entry is empty |
| 6 | Check languages are unique | Check whether any preferred language appears more than once | Verify that all preferred language entries are unique |
| 7 | Get closed captions settings again | Invoke `closedCaptionsSettings()` a second time | Verify that the API call succeeds |
| 8 | Compare settings | Compare the enabled state and preferred languages of the second read with the first | Verify that both reads return the same values |

---

<a id="accessibility_onclosedcaptionssettingschanged"></a>
### TestCase Name
Accessibility_onClosedCaptionsSettingsChanged

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_04

### TestCase Objective
Verify that a listener for the closed captions settings changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnClosedCaptionsSettingsChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="accessibility_highcontrastui"></a>
### TestCase Name
Accessibility_highContrastUI

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_05

### TestCase Objective
Verify that the high contrast UI setting can be read and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Get high contrast UI | Invoke `highContrastUI()` on the Accessibility interface | Verify that the API call succeeds and returns the high contrast UI setting |
| 3 | Log high contrast UI | Log the returned setting as `on` or `off` | Verify that the value is logged |
| 4 | Get high contrast UI again | Invoke `highContrastUI()` a second time | Verify that the API call succeeds |
| 5 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="accessibility_onhighcontrastuichanged"></a>
### TestCase Name
Accessibility_onHighContrastUIChanged

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_06

### TestCase Objective
Verify that a listener for the high contrast UI changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnHighContrastUIChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="accessibility_voiceguidancesettings"></a>
### TestCase Name
Accessibility_voiceGuidanceSettings

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_07

### TestCase Objective
Verify that voice guidance settings are returned, the speech rate is within the accepted range, and the settings do not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Get voice guidance settings | Invoke `voiceGuidanceSettings()` on the Accessibility interface | Verify that the API call succeeds and returns the voice guidance settings |
| 3 | Log enabled state | Log whether voice guidance is `on` or `off` | Verify that the enabled state is logged |
| 4 | Log speech rate | Log the returned speech rate | Verify that the speech rate is logged |
| 5 | Log navigation hints | Log whether navigation hints are `on` or `off` | Verify that the navigation hints state is logged |
| 6 | Check speech rate range | Check the returned speech rate value | Verify that the speech rate is a valid number greater than 0 and less than 10 |
| 7 | Get voice guidance settings again | Invoke `voiceGuidanceSettings()` a second time | Verify that the API call succeeds |
| 8 | Compare settings | Compare the enabled state, navigation hints and speech rate of the second read with the first (rate compared with a tolerance of 1e-9) | Verify that both reads return the same values |

---

<a id="accessibility_onvoiceguidancesettingschanged"></a>
### TestCase Name
Accessibility_onVoiceGuidanceSettingsChanged

### TestCase ID
FIREBOLT_NATIVE_ACCESSIBILITY_08

### TestCase Objective
Verify that a listener for the voice guidance settings changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Accessibility interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnVoiceGuidanceSettingsChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 4 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
