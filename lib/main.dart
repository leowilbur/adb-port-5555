import 'package:flutter/material.dart';
import 'dart:io';
import 'package:platform/platform.dart';

void main() {
  runApp(const AdbToolsApp());
}

class AdbToolsApp extends StatelessWidget {
  const AdbToolsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ADB Port 5555',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const AdbHomePage(),
    );
  }
}

class AdbHomePage extends StatefulWidget {
  const AdbHomePage({super.key});

  @override
  State<AdbHomePage> createState() => _AdbHomePageState();
}

class _AdbHomePageState extends State<AdbHomePage> {
  String _status = 'Ready';
  bool _isLoading = false;
  bool _hasRoot = false;
  String? _adbPath;
  String? _deviceIp;
  final Platform _platform = const LocalPlatform();

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }



  Future<void> _initializeApp() async {
    await _findAdbPath();
    await _checkRootAccess();
    await _getDeviceIp();
  }

  Future<void> _findAdbPath() async {
    setState(() {
      _status = 'Ready to enable ADB TCP mode';
    });

    // For this approach, we don't need to find ADB
    // We'll directly manipulate Android system properties
    if (_platform.isAndroid) {
      setState(() {
        _adbPath = 'system'; // Indicate we're using system approach
        _status = 'Ready to enable ADB TCP mode directly on Android';
      });
    } else {
      setState(() {
        _adbPath = null;
        _status = 'This app is designed for Android devices only';
      });
    }
  }



  Future<void> _checkRootAccess() async {
    if (_adbPath == null) return;

    try {
      final result = await Process.run('su', ['-c', 'echo "root_test"']);
      setState(() {
        _hasRoot = result.exitCode == 0;
        _status = _hasRoot
          ? 'Ready (Root access available)'
          : 'Ready (No root access - limited functionality)';
      });
    } catch (e) {
      setState(() {
        _hasRoot = false;
        _status = 'Ready (No root access - limited functionality)';
      });
    }
  }

  Future<void> _getDeviceIp() async {
    try {
      // Try multiple methods to get IP address
      List<String> ipCommands = [
        'ip route get 1.1.1.1 | grep -oP "src \\K\\S+"',
        'hostname -I | cut -d\' \' -f1',
        'ip addr show wlan0 | grep "inet " | cut -d\' \' -f6 | cut -d\'/\' -f1',
        'ifconfig wlan0 | grep "inet " | cut -d\' \' -f10',
      ];

      for (String command in ipCommands) {
        try {
          final result = await Process.run('sh', ['-c', command]);
          if (result.exitCode == 0) {
            final ip = result.stdout.toString().trim();
            if (ip.isNotEmpty && RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(ip)) {
              setState(() {
                _deviceIp = ip;
              });
              return;
            }
          }
        } catch (e) {
          // Try next command
        }
      }

      // Fallback: try to get IP from system properties
      try {
        final result = await Process.run('getprop', ['dhcp.wlan0.ipaddress']);
        if (result.exitCode == 0) {
          final ip = result.stdout.toString().trim();
          if (ip.isNotEmpty && RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(ip)) {
            setState(() {
              _deviceIp = ip;
            });
            return;
          }
        }
      } catch (e) {
        // Continue
      }

      setState(() {
        _deviceIp = 'Unable to detect';
      });
    } catch (e) {
      setState(() {
        _deviceIp = 'Error getting IP';
      });
    }
  }

  Future<ProcessResult> _runAdbCommand(List<String> args) async {
    if (_adbPath == null) {
      throw Exception('ADB not found');
    }

    if (_hasRoot) {
      // Use proper shell escaping for the command
      final command = '$_adbPath ${args.map((arg) => "'$arg'").join(' ')}';
      return await Process.run('su', ['-c', command]);
    } else {
      return await Process.run(_adbPath!, args);
    }
  }

  Future<void> _restartAdbTcp() async {
    setState(() {
      _isLoading = true;
      _status = 'Enabling ADB TCP mode...';
    });

    try {
      if (!_hasRoot) {
        setState(() {
          _status = 'Root access required!\n\nTo enable ADB TCP mode without root:\n1. Connect device to PC via USB\n2. Enable USB Debugging\n3. Run on PC: adb tcpip 5555\n4. Disconnect USB\n5. Connect wirelessly: adb connect <device_ip>:5555';
        });
        return;
      }

      // Method 1: Set persistent ADB TCP property
      setState(() {
        _status = 'Setting ADB TCP properties...';
      });

      final result1 = await Process.run('su', ['-c', 'setprop persist.adb.tcp.port 5555']);
      await Future.delayed(const Duration(milliseconds: 500));

      final result2 = await Process.run('su', ['-c', 'setprop ctl.restart adbd']);
      await Future.delayed(const Duration(seconds: 4));

      // Check if port is listening
      final checkResult = await Process.run('su', ['-c', 'ss -tln | grep :5555 || netstat -tln | grep :5555']);

      if (checkResult.exitCode == 0 && checkResult.stdout.toString().contains('5555')) {
        setState(() {
          _status = 'SUCCESS! ADB TCP enabled on port 5555\n\nYour device is now listening for connections.\n\nTo connect from another device:\nadb connect ${_deviceIp ?? "YOUR_DEVICE_IP"}:5555';
        });
        return;
      }

      // Method 2: Alternative approach
      setState(() {
        _status = 'Trying alternative method...';
      });

      await Process.run('su', ['-c', 'setprop service.adb.tcp.port 5555']);
      await Process.run('su', ['-c', 'stop adbd']);
      await Future.delayed(const Duration(seconds: 2));
      await Process.run('su', ['-c', 'start adbd']);
      await Future.delayed(const Duration(seconds: 3));

      final checkResult2 = await Process.run('su', ['-c', 'ss -tln | grep :5555 || netstat -tln | grep :5555']);

      if (checkResult2.exitCode == 0 && checkResult2.stdout.toString().contains('5555')) {
        setState(() {
          _status = 'SUCCESS! ADB TCP enabled on port 5555\n\nConnect from another device:\nadb connect ${_deviceIp ?? "YOUR_DEVICE_IP"}:5555';
        });
        return;
      }

      setState(() {
        _status = 'Failed to enable ADB TCP mode.\n\nYour device may not support this method.\n\nTry the USB method:\n1. Connect to PC\n2. Run: adb tcpip 5555\n3. Disconnect USB';
      });

    } catch (e) {
      setState(() {
        _status = 'Error: $e\n\nTry the standard method:\n1. Connect to PC via USB\n2. Run: adb tcpip 5555\n3. Disconnect USB';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('ADB Port 5555'),
        actions: [
          IconButton(
            icon: Icon(
              _hasRoot ? Icons.security : Icons.warning,
              color: _hasRoot ? Colors.green : Colors.orange,
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('System Information'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Platform: ${_platform.isAndroid ? 'Android' : 'Desktop'}'),
                      const SizedBox(height: 8),
                      Text('ADB Path: ${_adbPath ?? 'Not found'}'),
                      const SizedBox(height: 8),
                      Text('Root Access: ${_hasRoot ? 'Available' : 'Not available'}'),
                      const SizedBox(height: 12),
                      Text(
                        _hasRoot
                          ? 'ADB commands will run with elevated privileges.'
                          : 'Some ADB operations may fail without root access.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.developer_mode,
                size: 80,
                color: Colors.blue,
              ),
              const SizedBox(height: 20),
              const Text(
                'ADB TCP Port 5555',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _hasRoot ? Icons.check_circle : Icons.warning,
                    color: _hasRoot ? Colors.green : Colors.orange,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _hasRoot ? 'Root Available' : 'No Root Access',
                    style: TextStyle(
                      color: _hasRoot ? Colors.green : Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Device IP Display
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.wifi, color: Colors.blue[700], size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Device IP Address',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[300]!),
                      ),
                      child: Text(
                        _deviceIp ?? 'Detecting...',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Use this IP to connect: adb connect ${_deviceIp ?? "IP"}:5555',
                      style: TextStyle(
                        color: Colors.blue[600],
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _restartAdbTcp,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(_isLoading
                    ? 'Enabling...'
                    : 'Enable ADB TCP'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 20),
              if (!_hasRoot)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Colors.orange[700], size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'For best results, run with root privileges',
                          style: TextStyle(
                            color: Colors.orange[700],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Text(
                  _status,
                  style: const TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
