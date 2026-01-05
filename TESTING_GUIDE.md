# Testing Guide - Eventyr Mobile App

## Quick Start

### 1. Check Available Devices

```bash
cd /Users/malikhoveling/eventyr_mobile
flutter devices
```

This will show you all available devices (simulators, emulators, physical devices).

---

## Testing Options

### Option 1: iOS Simulator (Recommended for Mac)

**Prerequisites:**
- Xcode installed (you have this)
- iOS Simulator available

**Steps:**

1. **Open iOS Simulator:**
   ```bash
   open -a Simulator
   ```
   Or launch from Xcode: Xcode → Open Developer Tool → Simulator

2. **Run the app:**
   ```bash
   cd /Users/malikhoveling/eventyr_mobile
   flutter run
   ```
   
   Or specifically for iOS:
   ```bash
   flutter run -d ios
   ```

3. **Select device when prompted:**
   - If multiple simulators are open, Flutter will ask which one to use
   - Choose any iPhone (iPhone 15 Pro recommended)

---

### Option 2: Android Emulator

**Prerequisites:**
- Android Studio installed
- Android emulator created

**Steps:**

1. **Start Android Emulator:**
   - Open Android Studio
   - Tools → Device Manager
   - Click Play button on an emulator

2. **Run the app:**
   ```bash
   cd /Users/malikhoveling/eventyr_mobile
   flutter run -d android
   ```

---

### Option 3: Physical Device (Best for GPS Testing)

#### iOS Device:

1. **Connect iPhone via USB**
2. **Trust the computer** on your iPhone
3. **Enable Developer Mode** on iPhone:
   - Settings → Privacy & Security → Developer Mode → ON
4. **Run:**
   ```bash
   flutter run -d ios
   ```
5. **Trust developer certificate** on iPhone when prompted

#### Android Device:

1. **Enable Developer Options:**
   - Settings → About Phone → Tap "Build Number" 7 times
2. **Enable USB Debugging:**
   - Settings → Developer Options → USB Debugging → ON
3. **Connect via USB**
4. **Run:**
   ```bash
   flutter run -d android
   ```

---

## Testing Features

### 1. Authentication
- ✅ Login with existing account
- ✅ Sign up new account
- ✅ Auto-navigation after login

### 2. Sessions (Coach)
- ✅ View sessions list
- ✅ Create new session
- ✅ Open live session
- ✅ Place waypoints on map
- ✅ View real-time location

### 3. Sessions (Athlete)
- ✅ View joined sessions
- ✅ Record training session
- ✅ GPS tracking
- ✅ Add heart rate
- ✅ Save activity

### 4. Location Services
- ✅ Request location permission
- ✅ Real-time GPS tracking
- ✅ Map display

---

## Common Issues & Solutions

### Issue: "No devices found"

**Solution:**
```bash
# For iOS - make sure simulator is running
open -a Simulator

# For Android - start emulator from Android Studio
# Or check if device is connected:
flutter devices
```

### Issue: "CocoaPods not installed" (iOS)

**Solution:**
```bash
# Install CocoaPods (may need password)
sudo gem install cocoapods

# Then install pods
cd ios
pod install
cd ..
flutter run
```

### Issue: Maps not showing

**Solution:**
- Google Maps requires an API key for production
- For development, it may work with default settings
- To add API key later, see: `android/app/src/main/AndroidManifest.xml` and `ios/Runner/AppDelegate.swift`

### Issue: Location permission denied

**Solution:**
- iOS: Settings → Privacy → Location Services → Eventyr Mobile → Allow
- Android: Settings → Apps → Eventyr Mobile → Permissions → Location → Allow

### Issue: Build errors

**Solution:**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

---

## Hot Reload & Development

While the app is running:

- **Press `r`** - Hot reload (fast, keeps state)
- **Press `R`** - Hot restart (full restart)
- **Press `q`** - Quit
- **Press `h`** - Help

---

## Testing Checklist

- [ ] App launches successfully
- [ ] Login works
- [ ] Signup works
- [ ] Sessions list loads
- [ ] Create session works (coach)
- [ ] Live session opens (coach)
- [ ] Map displays
- [ ] Location permission requested
- [ ] GPS tracking works
- [ ] Waypoint placement works
- [ ] Training recorder works (athlete)
- [ ] Heart rate input works
- [ ] Save activity works

---

## Next Steps After Testing

1. **Add Google Maps API Key** (for production maps)
2. **Test on real device** (for GPS accuracy)
3. **Test background location** (if needed)
4. **Customize UI/UX**
5. **Add any missing features**

---

## Quick Commands Reference

```bash
# List devices
flutter devices

# Run on specific device
flutter run -d <device-id>

# Run on iOS
flutter run -d ios

# Run on Android
flutter run -d android

# Clean build
flutter clean

# Get dependencies
flutter pub get

# Check for issues
flutter doctor

# Analyze code
flutter analyze
```

---

## Need Help?

If you encounter issues:
1. Check `flutter doctor` output
2. Check device connection: `flutter devices`
3. Try clean build: `flutter clean && flutter pub get`
4. Check console output for error messages

