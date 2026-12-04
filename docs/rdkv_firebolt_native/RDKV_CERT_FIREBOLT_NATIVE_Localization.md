## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Localization

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Localization_country](#localization_country)
   - [Localization_preferredAudioLanguages](#localization_preferredaudiolanguages)
   - [Localization_presentationLanguage](#localization_presentationlanguage)
   - [Localization_timeZone](#localization_timezone)
   - [Localization_onCountryChanged](#localization_oncountrychanged)
   - [Localization_onPreferredAudioLanguagesChanged](#localization_onpreferredaudiolanguageschanged)
   - [Localization_onPresentationLanguageChanged](#localization_onpresentationlanguagechanged)
   - [Localization_onTimeZoneChanged](#localization_ontimezonechanged)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Localization` interface exposes the device country, preferred audio languages, presentation language and time zone, along with change-event subscriptions. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

<a id="localization_country"></a>
### TestCase Name
Localization_country

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_01

### TestCase Objective
Verify that the device country code is returned in a valid format and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Get country | Invoke `country()` on the Localization interface | Verify that the API call succeeds and returns the country code |
| 3 | Log country | Log the returned country code | Verify that the value is logged |
| 4 | Check country code format | Check that the returned value is exactly two upper-case letters (ISO 3166-1 alpha-2) | Verify that the country code is a two-letter upper-case code |
| 5 | Get country again | Invoke `country()` a second time | Verify that the API call succeeds |
| 6 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="localization_preferredaudiolanguages"></a>
### TestCase Name
Localization_preferredAudioLanguages

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_02

### TestCase Objective
Verify that the preferred audio languages are returned, contain no empty entries, and do not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Get preferred audio languages | Invoke `preferredAudioLanguages()` on the Localization interface | Verify that the API call succeeds and returns the list of languages |
| 3 | Log preferred audio languages | Log the languages as a comma-separated list, or `(none)` if the list is empty | Verify that the languages are logged |
| 4 | Check languages are not empty | Go through each entry in the list and check that it is not an empty string | Verify that no language entry is empty |
| 5 | Get preferred audio languages again | Invoke `preferredAudioLanguages()` a second time | Verify that the API call succeeds |
| 6 | Compare lists | Compare the second list with the first | Verify that both reads return the same list |

---

<a id="localization_presentationlanguage"></a>
### TestCase Name
Localization_presentationLanguage

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_03

### TestCase Objective
Verify that the presentation language is returned as a well-formed language tag and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Get presentation language | Invoke `presentationLanguage()` on the Localization interface | Verify that the API call succeeds and returns the presentation language |
| 3 | Log presentation language | Log the returned language | Verify that the value is logged |
| 4 | Check language tag format | Check that the value starts with a 2 or 3 letter language code, optionally followed by hyphen-separated alphanumeric parts of 1 to 8 characters each (for example `en`, `en-US`, `zh-Hant-TW`) | Verify that the value is a well-formed BCP 47 language tag |
| 5 | Get presentation language again | Invoke `presentationLanguage()` a second time | Verify that the API call succeeds |
| 6 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="localization_timezone"></a>
### TestCase Name
Localization_timeZone

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_04

### TestCase Objective
Verify that the time zone is returned as a valid zone name and that the value does not change between consecutive reads

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Get time zone | Invoke `timeZone()` on the Localization interface | Verify that the API call succeeds and returns the time zone |
| 3 | Log time zone | Log the returned time zone | Verify that the value is logged |
| 4 | Check time zone name | Check that the value is not empty and contains only letters, digits and the characters `/`, `_`, `-` and `+` | Verify that the value is a valid time zone name |
| 5 | Get time zone again | Invoke `timeZone()` a second time | Verify that the API call succeeds |
| 6 | Compare values | Compare the second value with the first | Verify that both values are the same |

---

<a id="localization_oncountrychanged"></a>
### TestCase Name
Localization_onCountryChanged

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_05

### TestCase Objective
Verify that a listener for the country changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnCountryChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="localization_onpreferredaudiolanguageschanged"></a>
### TestCase Name
Localization_onPreferredAudioLanguagesChanged

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_06

### TestCase Objective
Verify that a listener for the preferred audio languages changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnPreferredAudioLanguagesChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="localization_onpresentationlanguagechanged"></a>
### TestCase Name
Localization_onPresentationLanguageChanged

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_07

### TestCase Objective
Verify that a listener for the presentation language changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnPresentationLanguageChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
| 3 | Log subscription ID | Log the returned subscription ID | Verify that the subscription ID is logged |
| 4 | Unsubscribe from event | Invoke `unsubscribe()` with the subscription ID | Verify that the unsubscription succeeds |

---

<a id="localization_ontimezonechanged"></a>
### TestCase Name
Localization_onTimeZoneChanged

### TestCase ID
FIREBOLT_NATIVE_LOCALIZATION_08

### TestCase Objective
Verify that a listener for the time zone changed event can be registered and removed

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Localization interface | Verify that the interface is created successfully |
| 2 | Subscribe to event | Invoke `subscribeOnTimeZoneChanged()` with a callback that ignores the event | Verify that the subscription succeeds and a subscription ID is returned |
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
