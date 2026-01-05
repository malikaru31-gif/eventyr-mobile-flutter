# iOS Simulator Setup Guide

## Step-by-Step Instructions

### Step 1: Install CocoaPods (One-time setup)

CocoaPods is required for iOS dependencies. Install it:

```bash
sudo gem install cocoapods
```

**Note:** This may ask for your password. Type it and press Enter.

If you get permission errors, you might need to use:
```bash
sudo gem install -n /usr/local/bin cocoapods
```

---

### Step 2: Install iOS Dependencies

Navigate to the iOS folder and install pods:

```bash
cd /Users/malikhoveling/eventyr_mobile
cd ios
pod install
cd ..
```

This downloads all iOS-specific dependencies. It may take a few minutes the first time.

---

### Step 3: Open iOS Simulator

**Option A: Via Terminal**
```bash
open -a Simulator
```

**Option B: Via Xcode**
- Open Xcode
- Xcode → Open Developer Tool → Simulator

Wait for the simulator to fully boot (you'll see the iOS home screen).

---

### Step 4: Run the Flutter App

```bash
cd /Users/malikhoveling/eventyr_mobile
flutter run
```

Flutter will:
1. Build the app (first time takes a few minutes)
2. Launch it on the simulator
3. Show you hot reload options

---

## Quick Commands (All in one)

If CocoaPods is already installed, you can do:

```bash
cd /Users/malikhoveling/eventyr_mobile
cd ios && pod install && cd ..  # Install dependencies
open -a Simulator                # Open simulator
flutter run                      # Run app
```

---

## Troubleshooting

### Issue: "CocoaPods not installed"

**Solution:**
```bash
sudo gem install cocoapods
```

### Issue: "Command not found: pod"

After installing, you may need to add it to PATH:
```bash
export PATH="$PATH:/usr/local/bin"
```

Or restart your terminal.

### Issue: "Pod install fails"

Try:
```bash
cd ios
pod deintegrate
pod install
cd ..
```

### Issue: "Simulator not found"

Make sure Xcode is installed:
```bash
xcode-select --install
```

Then open Simulator:
```bash
open -a Simulator
```

### Issue: "Build fails"

Try:
```bash
flutter clean
cd ios
pod install
cd ..
flutter run
```

---

## Once Running

- **Press `r`** - Hot reload (fast update)
- **Press `R`** - Hot restart (full restart)
- **Press `q`** - Quit

Hot reload is usually enough after code changes!

