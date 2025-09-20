# ADB Tools - Android Debug Bridge TCP Manager

A Flutter app that helps you enable ADB TCP mode on Android devices for wireless debugging.

## 🚀 Features

- **Auto ADB Detection**: Automatically finds ADB installation on your device
- **Manual Path Input**: Enter custom ADB path if auto-detection fails
- **Root Support**: Works with and without root access
- **TCP Mode**: Enable ADB over TCP/IP on port 5555
- **Cross Platform**: Works on Android and Desktop

## 📱 Installation

### For Android Users

1. **Install ADB in Termux** (Recommended):
   ```bash
   pkg update
   pkg install android-tools
   ```

2. **Install the APK**:
   - Download `app-debug.apk` from the `build/app/outputs/flutter-apk/` folder
   - Install on your Android device
   - Grant necessary permissions

3. **Find ADB Path** (if auto-detection fails):
   - Run the helper script in Termux: `./find_adb.sh`
   - Copy the path shown and paste it in the app's manual input field

## 🔧 Usage

### Method 1: Auto Detection
1. Open the app
2. The app will automatically search for ADB
3. If found, you'll see "Root Available" or "No Root Access"
4. Tap "Restart ADB TCP" to enable wireless mode

### Method 2: Manual Path
1. If ADB is not found automatically
2. Enter the ADB path in the text field (e.g., `/data/data/com.termux/files/usr/bin/adb`)
3. Tap "Set" to test the path
4. Once verified, tap "Restart ADB TCP"

### Method 3: Using Helper Script
1. In Termux, run: `./find_adb.sh`
2. Copy the path it finds
3. Paste in the app's manual input field

## 🛠️ Troubleshooting

### ADB Not Found
- **Termux**: `pkg install android-tools`
- **Manual**: Download ADB binary to `/data/local/tmp/adb`
- **Root**: Copy ADB to `/system/bin/adb`

### Common ADB Paths
- `/data/data/com.termux/files/usr/bin/adb` (Termux)
- `/system/bin/adb` (System)
- `/data/local/tmp/adb` (Manual install)

### Permission Issues
- Enable USB Debugging in Developer Options
- Grant root access if available
- Connect via USB first before enabling TCP mode

### TCP Connection
After enabling TCP mode:
1. Find your device IP: Settings > About Phone > Status
2. Connect from another device: `adb connect <device_ip>:5555`

## 🔍 Debug Information

The app shows detailed debug info including:
- ADB path being used
- Root access status
- Platform detection
- Command execution details
- Error messages with context

## 📁 Files

- `adb_tools_app/` - Flutter app source code
- `find_adb.sh` - Helper script to find ADB path
- `build/app/outputs/flutter-apk/app-debug.apk` - Installable APK

## 🏗️ Building

```bash
cd adb_tools_app
flutter build apk --debug
```

## 📝 Notes

- Requires Android device with Developer Options enabled
- USB Debugging must be enabled
- Root access is optional but recommended
- Works best with Termux-installed ADB
- TCP mode requires initial USB connection
