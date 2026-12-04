## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Metrics

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Metrics_ready](#metrics_ready)
   - [Metrics_signIn](#metrics_signin)
   - [Metrics_signOut](#metrics_signout)
   - [Metrics_startContent](#metrics_startcontent)
   - [Metrics_stopContent](#metrics_stopcontent)
   - [Metrics_page](#metrics_page)
   - [Metrics_error](#metrics_error)
   - [Metrics_mediaLoadStart](#metrics_medialoadstart)
   - [Metrics_mediaPlay](#metrics_mediaplay)
   - [Metrics_mediaPlaying](#metrics_mediaplaying)
   - [Metrics_mediaPause](#metrics_mediapause)
   - [Metrics_mediaWaiting](#metrics_mediawaiting)
   - [Metrics_mediaSeeking](#metrics_mediaseeking)
   - [Metrics_mediaSeeked](#metrics_mediaseeked)
   - [Metrics_mediaRateChanged](#metrics_mediaratechanged)
   - [Metrics_mediaRenditionChanged](#metrics_mediarenditionchanged)
   - [Metrics_mediaEnded](#metrics_mediaended)
   - [Metrics_event](#metrics_event)
   - [Metrics_appInfo](#metrics_appinfo)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Metrics` interface lets an app report lifecycle, sign-in, content, page, error, media playback, generic event and build information to the platform. The APIs return no value, so each test verifies that the platform accepts the call. Every call reports a real metrics event on the device. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

<a id="metrics_ready"></a>
### TestCase Name
Metrics_ready

### TestCase ID
FIREBOLT_NATIVE_METRICS_01

### TestCase Objective
Verify that the platform accepts the app ready metrics event

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report ready | Invoke `ready()` on the Metrics interface | Verify that the API call succeeds |

---

<a id="metrics_signin"></a>
### TestCase Name
Metrics_signIn

### TestCase ID
FIREBOLT_NATIVE_METRICS_02

### TestCase Objective
Verify that the platform accepts the sign-in metrics event

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report sign in | Invoke `signIn()` on the Metrics interface | Verify that the API call succeeds |

---

<a id="metrics_signout"></a>
### TestCase Name
Metrics_signOut

### TestCase ID
FIREBOLT_NATIVE_METRICS_03

### TestCase Objective
Verify that the platform accepts the sign-out metrics event

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report sign out | Invoke `signOut()` on the Metrics interface | Verify that the API call succeeds |

---

<a id="metrics_startcontent"></a>
### TestCase Name
Metrics_startContent

### TestCase ID
FIREBOLT_NATIVE_METRICS_04

### TestCase Objective
Verify that the platform accepts the start content metrics event with and without the optional entity ID and age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report start content with entity ID | Invoke `startContent()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report start content with no parameters | Invoke `startContent()` with no entity ID and no age policy | Verify that the API call succeeds |
| 4 | Report start content for each age policy | Invoke `startContent()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_stopcontent"></a>
### TestCase Name
Metrics_stopContent

### TestCase ID
FIREBOLT_NATIVE_METRICS_05

### TestCase Objective
Verify that the platform accepts the stop content metrics event with and without the optional entity ID and age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report stop content with entity ID | Invoke `stopContent()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report stop content with no parameters | Invoke `stopContent()` with no entity ID and no age policy | Verify that the API call succeeds |
| 4 | Report stop content for each age policy | Invoke `stopContent()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_page"></a>
### TestCase Name
Metrics_page

### TestCase ID
FIREBOLT_NATIVE_METRICS_06

### TestCase Objective
Verify that the platform accepts the page metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report page | Invoke `page()` with page ID `home` and no age policy | Verify that the API call succeeds |
| 3 | Report page for each age policy | Invoke `page()` with page ID `home` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_error"></a>
### TestCase Name
Metrics_error

### TestCase ID
FIREBOLT_NATIVE_METRICS_07

### TestCase Objective
Verify that the platform accepts the error metrics event for every error type, with extra parameters, and with every age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report error with required parameters | Invoke `error()` with type `Other`, code `TEST-001`, description `metrics test error`, visible `true`, and no parameters or age policy | Verify that the API call succeeds |
| 3 | Report error for each error type | Invoke `error()` with code `TEST-001`, description `metrics test error`, visible `true` once for each error type: `Network`, `Media`, `Restriction`, `Entitlement`, `Other` | Verify that the API call succeeds for every error type |
| 4 | Report error with parameters | Invoke `error()` with type `Other`, code `TEST-002`, description `metrics test error with parameters`, visible `false`, and parameters `source=metrics-test` and `attempt=1` | Verify that the API call succeeds |
| 5 | Report error for each age policy | Invoke `error()` with type `Other`, code `TEST-001`, description `metrics test error`, visible `true` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_medialoadstart"></a>
### TestCase Name
Metrics_mediaLoadStart

### TestCase ID
FIREBOLT_NATIVE_METRICS_08

### TestCase Objective
Verify that the platform accepts the media load start metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media load start | Invoke `mediaLoadStart()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media load start for each age policy | Invoke `mediaLoadStart()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaplay"></a>
### TestCase Name
Metrics_mediaPlay

### TestCase ID
FIREBOLT_NATIVE_METRICS_09

### TestCase Objective
Verify that the platform accepts the media play metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media play | Invoke `mediaPlay()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media play for each age policy | Invoke `mediaPlay()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaplaying"></a>
### TestCase Name
Metrics_mediaPlaying

### TestCase ID
FIREBOLT_NATIVE_METRICS_10

### TestCase Objective
Verify that the platform accepts the media playing metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media playing | Invoke `mediaPlaying()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media playing for each age policy | Invoke `mediaPlaying()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediapause"></a>
### TestCase Name
Metrics_mediaPause

### TestCase ID
FIREBOLT_NATIVE_METRICS_11

### TestCase Objective
Verify that the platform accepts the media pause metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media pause | Invoke `mediaPause()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media pause for each age policy | Invoke `mediaPause()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediawaiting"></a>
### TestCase Name
Metrics_mediaWaiting

### TestCase ID
FIREBOLT_NATIVE_METRICS_12

### TestCase Objective
Verify that the platform accepts the media waiting metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media waiting | Invoke `mediaWaiting()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media waiting for each age policy | Invoke `mediaWaiting()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaseeking"></a>
### TestCase Name
Metrics_mediaSeeking

### TestCase ID
FIREBOLT_NATIVE_METRICS_13

### TestCase Objective
Verify that the platform accepts the media seeking metrics event with a percentage target, a target in seconds, and every age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report seek to percentage | Invoke `mediaSeeking()` with entity ID `metrics-test-entity`, target `0.5` (a percentage of the content) and no age policy | Verify that the API call succeeds |
| 3 | Report seek to seconds | Invoke `mediaSeeking()` with entity ID `metrics-test-entity`, target `120` (seconds) and no age policy | Verify that the API call succeeds |
| 4 | Report seek for each age policy | Invoke `mediaSeeking()` with entity ID `metrics-test-entity` and target `0.5` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaseeked"></a>
### TestCase Name
Metrics_mediaSeeked

### TestCase ID
FIREBOLT_NATIVE_METRICS_14

### TestCase Objective
Verify that the platform accepts the media seeked metrics event with a percentage position, a position in seconds, and every age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report seeked to percentage | Invoke `mediaSeeked()` with entity ID `metrics-test-entity`, position `0.5` (a percentage of the content) and no age policy | Verify that the API call succeeds |
| 3 | Report seeked to seconds | Invoke `mediaSeeked()` with entity ID `metrics-test-entity`, position `120` (seconds) and no age policy | Verify that the API call succeeds |
| 4 | Report seeked for each age policy | Invoke `mediaSeeked()` with entity ID `metrics-test-entity` and position `0.5` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaratechanged"></a>
### TestCase Name
Metrics_mediaRateChanged

### TestCase ID
FIREBOLT_NATIVE_METRICS_15

### TestCase Objective
Verify that the platform accepts the media rate changed metrics event for several playback rates and every age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report normal rate | Invoke `mediaRateChanged()` with entity ID `metrics-test-entity`, rate `1.0` and no age policy | Verify that the API call succeeds |
| 3 | Report each playback rate | Invoke `mediaRateChanged()` with entity ID `metrics-test-entity` and no age policy once for each rate: `0.5`, `1.5`, `2.0`, `4.0` | Verify that the API call succeeds for every rate |
| 4 | Report rate for each age policy | Invoke `mediaRateChanged()` with entity ID `metrics-test-entity` and rate `1.0` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediarenditionchanged"></a>
### TestCase Name
Metrics_mediaRenditionChanged

### TestCase ID
FIREBOLT_NATIVE_METRICS_16

### TestCase Objective
Verify that the platform accepts the media rendition changed metrics event with and without a profile, and with every age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report rendition | Invoke `mediaRenditionChanged()` with entity ID `metrics-test-entity`, bitrate `5000000`, width `1920`, height `1080`, and no profile or age policy | Verify that the API call succeeds |
| 3 | Report rendition with profile | Invoke `mediaRenditionChanged()` with entity ID `metrics-test-entity`, bitrate `15000000`, width `3840`, height `2160`, profile `HDR10` and no age policy | Verify that the API call succeeds |
| 4 | Report rendition for each age policy | Invoke `mediaRenditionChanged()` with entity ID `metrics-test-entity`, bitrate `5000000`, width `1920`, height `1080` and no profile once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_mediaended"></a>
### TestCase Name
Metrics_mediaEnded

### TestCase ID
FIREBOLT_NATIVE_METRICS_17

### TestCase Objective
Verify that the platform accepts the media ended metrics event with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report media ended | Invoke `mediaEnded()` with entity ID `metrics-test-entity` and no age policy | Verify that the API call succeeds |
| 3 | Report media ended for each age policy | Invoke `mediaEnded()` with entity ID `metrics-test-entity` once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_event"></a>
### TestCase Name
Metrics_event

### TestCase ID
FIREBOLT_NATIVE_METRICS_18

### TestCase Objective
Verify that the platform accepts a generic metrics event with a schema and data, with and without an age policy

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report event | Invoke `event()` with schema `https://example.com/schemas/metrics-test-event/v1`, data `{"source":"metrics-test"}` and no age policy. The platform may reject a schema it does not know, so the schema in the test source may need to be changed for a given device | Verify that the API call succeeds |
| 3 | Report event for each age policy | Invoke `event()` with the same schema and data once for each age policy: `ADULT`, `CHILD`, `TEEN` | Verify that the API call succeeds for every age policy |

---

<a id="metrics_appinfo"></a>
### TestCase Name
Metrics_appInfo

### TestCase ID
FIREBOLT_NATIVE_METRICS_19

### TestCase Objective
Verify that the platform accepts the app build identifier

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Metrics interface | Verify that the interface is created successfully |
| 2 | Report app info | Invoke `appInfo()` with build `1.0.0-metrics-test` | Verify that the API call succeeds |
| 3 | Log build | Log the build string that was sent | Verify that the value is logged |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 19 mins

**Priority** : High

**Release Version** : M155

<div align="right"><a href="#testscript-name">Go to Top</a></div>
