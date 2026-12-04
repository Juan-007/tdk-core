## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Advertising

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Advertising_advertisingId](#advertising_advertisingid)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Advertising` interface exposes the advertising identifier, its type and the limit ad tracking flag. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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
| 1 | Configure `advertising.ifaType` | Set to `dpid`, `sspid` or `sessionid`. It is compared with the identifier type returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |
| 2 | Configure `advertising.lmt` | Set to `0` or `1`. It is compared with the limit ad tracking value returned by the API; if unset, the comparison is skipped | Verify that the value is correctly configured in the YAML file |

## Test Cases

<a id="advertising_advertisingid"></a>
### TestCase Name
Advertising_advertisingId

### TestCase ID
FIREBOLT_NATIVE_ADVERTISING_01

### TestCase Objective
Verify that the advertising identifier, its type and the limit ad tracking flag are valid, do not change between consecutive reads and match the configuration

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Advertising interface | Verify that the interface is created successfully |
| 2 | Get advertising ID | Invoke `advertisingId()` on the Advertising interface. If the call fails the test ends here | Verify that the API call succeeds and returns the advertising identifier |
| 3 | Log identifier | Log the identifier (`ifa`) | Verify that the value is logged |
| 4 | Log identifier type | Log the identifier type (`ifa_type`) | Verify that the value is logged |
| 5 | Log limit ad tracking | Log the limit ad tracking flag (`lmt`) | Verify that the value is logged |
| 6 | Check identifier format | Check that `ifa` is a canonical UUID (8-4-4-4-12 hexadecimal digits separated by hyphens) | Verify that the identifier is a valid UUID |
| 7 | Check identifier type is a recognized value | Check that `ifa_type` is one of `dpid`, `sspid` or `sessionid` | Verify that the identifier type is `dpid`, `sspid` or `sessionid` |
| 8 | Check limit ad tracking value | Check that `lmt` is `"0"` (disabled) or `"1"` (enabled) | Verify that the limit ad tracking flag is `0` or `1` |
| 9 | Get advertising ID again | Invoke `advertisingId()` a second time | Verify that the API call succeeds |
| 10 | Compare values | Compare `ifa`, `ifa_type` and `lmt` of the second read with the first | Verify that both reads return the same values |
| 11 | Compare with configuration | Loop over the keys `ifaType` and `lmt`: for each key, if `advertising.<key>` is set in the YAML compare the returned `ifa_type` or `lmt` value with it; if it is not set, skip that comparison and log that it was skipped. The `ifa` value is not compared with the configuration | Verify that `ifa_type` matches `advertising.ifaType` and `lmt` matches `advertising.lmt` when they are set |

## Plugin Post-conditions

### Plugin Post-condition 1: Disconnect_From_Firebolt

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Disconnect | Disconnect from the Firebolt endpoint | Verify that the disconnect from the Firebolt endpoint succeeds |

## Test Attributes

**Supported Models** : Video_Accelerator, RPI-Client

**Estimated duration** : 1 min

**Priority** : High

**Release Version** : M155
