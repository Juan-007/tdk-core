## TestScript Name
RDKV_CERT_FIREBOLT_NATIVE_Stats

## Table of Contents

1. [Objective](#objective)
2. [Plugin Pre-conditions](#plugin-pre-conditions)
3. [Test Cases](#test-cases)
   - [Stats_memoryUsage](#stats_memoryusage)
4. [Plugin Post-conditions](#plugin-post-conditions)
5. [Test Attributes](#test-attributes)

## Objective

The `Firebolt::Stats` interface exposes the memory usage and memory limits of the app container. It is run on-device via the `firebolt-native` GoogleTest binary over a Firebolt WebSocket connection.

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

<a id="stats_memoryusage"></a>
### TestCase Name
Stats_memoryUsage

### TestCase ID
FIREBOLT_NATIVE_STATS_01

### TestCase Objective
Verify that the memory usage and limits are returned and are consistent with each other and with the system memory

### Test Steps

| # | Step Name | Step Description | Expected Result |
| --- | --- | --- | --- |
| 1 | Create interface | Create the Firebolt Stats interface | Verify that the interface is created successfully |
| 2 | Get memory usage | Invoke `memoryUsage()` on the Stats interface | Verify that the API call succeeds and returns the memory usage |
| 3 | Log user memory | Log the user memory used and the user memory limit in MiB | Verify that the value is logged |
| 4 | Log GPU memory | Log the GPU memory used and the GPU memory limit in MiB | Verify that the value is logged |
| 5 | Check user memory limit | Check the returned user memory limit | Verify that the user memory limit is greater than 0 |
| 6 | Check user memory used | Check the returned user memory used (a running app cannot use 0) | Verify that the user memory used is greater than 0 |
| 7 | Compare user memory with limit | If the user memory limit is greater than 0, compare the user memory used with the limit | Verify that the user memory used is not greater than the user memory limit |
| 8 | Compare GPU memory with limit | If the GPU memory limit is greater than 0, compare the GPU memory used with the limit; otherwise skip the comparison and log that the GPU limit is not reported | Verify that the GPU memory used is not greater than the GPU memory limit when a limit is reported |
| 9 | Read system memory | Read `MemTotal` and `MemFree` from `/proc/meminfo` on the device. If the file cannot be read the test ends here and logs that the cross-check was skipped | Verify that the system memory values are read when `/proc/meminfo` is readable |
| 10 | Log system memory | Log the total, free and in-use (total minus free, including cache) system memory in MiB | Verify that the value is logged |
| 11 | Compare user memory limit with system memory | Compare the user memory limit with the total system memory | Verify that the user memory limit is not greater than the total system memory |
| 12 | Compare user memory used with system memory | Compare the user memory used with the system memory in use | Verify that the user memory used is not greater than the system memory in use |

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
