# Ticket Scanner App

A Flutter mobile application for scanning and validating event tickets for the Home Run with Pipita ticketing system.

## Features

### Scanner Features
- **Secure Authentication**: Scanner-only login with role-based access control
- **QR Code Scanning**: Fast and reliable ticket validation using device camera
- **Real-time Check-in**: Instant ticket verification with visual feedback
- **Offline-ready**: Secure local storage for authentication tokens

### Admin Features (ADMIN role only)
- **Dashboard**: Real-time statistics and analytics
  - Total events, orders, users, and revenue
  - Recent orders overview
  - Quick access to all admin functions
  
- **Events Management**:
  - View all events with status filtering
  - Event details with ticket tier information
  - Sales progress tracking
  - Lottery status monitoring
  
- **Orders Management**:
  - View all orders with filtering by status and payment status
  - Order details with customer information
  - Payment provider tracking
  - Order items breakdown
  
- **Users Management**:
  - View all users with role and status filtering
  - Update user roles (Admin, Scanner, User)
  - Activate/deactivate user accounts
  - User information overview

### User Features (All authenticated users)
- ✅ **Registration & Authentication**: Create account and login
- ✅ **Browse Events**: View all published events
- ✅ **Event Details**: See full event information and ticket tiers
- ✅ **Ticket Purchase**: Buy tickets with Stripe/Paystack payment
- ✅ **Lottery Entry**: Enter event lotteries and check eligibility
- ✅ **My Orders**: View order history with status tracking
- ✅ **My Tickets**: View tickets with QR codes for check-in
- ✅ **QR Code Display**: Individual ticket QR codes with sharing

### UI/UX
- **User-friendly Interface**: Clean, modern UI with Material Design 3
- **Role-based Navigation**: Scanners see scanner-only features, Admins see full menu
- **Responsive Design**: Optimized for various screen sizes
- **Pull-to-refresh**: Easy data updates across all screens

## Prerequisites

- Flutter SDK 3.38.5 or higher
- Dart 3.10.4 or higher
- Android Studio / Xcode for mobile development
- Backend API running (default: http://localhost:4001/api)

## Installation

1. **Clone the repository**
   ```bash
   cd /Users/vickyjunior/projects/vdm/digital_agency/ticket_scanner_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure API endpoint**
   
   Edit `lib/utils/constants.dart` to set your backend URL:
   - For Android Emulator: `http://10.0.2.2:4001/api`
   - For iOS Simulator: `http://localhost:4001/api`
   - For physical devices: Use your computer's local IP address

## Running the App

### Android
```bash
flutter run
```

### iOS
```bash
flutter run -d ios
```

### Specific device
```bash
# List available devices
flutter devices

# Run on specific device
flutter run -d <device-id>
```

## Building for Production

### Android APK
```bash
flutter build apk --release
```

### Android App Bundle
```bash
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## Login Credentials

Use scanner or admin credentials from your backend:

**Scanner User** (from seeds):
- Email: `scanner@homerunwithpipita.com`
- Password: `Admin123!`

**Admin User** (from seeds):
- Email: `admin@homerunwithpipita.com`
- Password: `Admin123!`

## App Structure

```
lib/
├── api/
│   └── api_client.dart              # Dio HTTP client with interceptors
├── models/
│   ├── user.dart                    # User model
│   ├── ticket.dart                  # Ticket & CheckInResponse models
│   ├── event.dart                   # Event & TicketTier models
│   └── order.dart                   # Order & OrderItem models
├── screens/
│   ├── splash_screen.dart           # Initial loading & auth check
│   ├── login_screen.dart            # Authentication screen
│   ├── home_screen.dart             # Main menu with role-based navigation
│   ├── scanner_screen.dart          # QR code scanner & check-in
│   ├── dashboard_screen.dart        # Admin dashboard with stats
│   ├── events_screen.dart           # Events list with filtering
│   ├── event_details_screen.dart    # Event details & ticket tiers
│   ├── orders_screen.dart           # Orders list with filtering
│   ├── order_details_screen.dart    # Order details & items
│   └── users_screen.dart            # Users management
├── services/
│   ├── auth_service.dart            # Authentication state management
│   ├── scanner_service.dart         # Ticket scanning & check-in logic
│   └── admin_service.dart           # Admin operations (events, orders, users)
├── utils/
│   └── constants.dart               # App constants & configuration
└── main.dart                        # App entry point with providers & routes
```

## Permissions

### Android
- `CAMERA`: Required for QR code scanning
- `INTERNET`: Required for API communication

### iOS
- `NSCameraUsageDescription`: Camera access for ticket scanning

## Troubleshooting

### Cannot connect to backend
- Ensure backend is running on the correct port
- For Android Emulator, use `10.0.2.2` instead of `localhost`
- For physical devices, use your computer's local IP address
- Check firewall settings

### Camera not working
- Grant camera permissions in device settings
- Ensure proper permissions are set in AndroidManifest.xml / Info.plist

### Login fails
- Verify backend API is accessible
- Check that user has SCANNER or ADMIN role
- Review network logs for detailed error messages

## Dependencies

- **dio**: HTTP client for API requests
- **provider**: State management
- **mobile_scanner**: QR code scanning
- **flutter_secure_storage**: Secure token storage
- **google_fonts**: Custom typography
- **intl**: Date/time formatting

## License

Copyright © 2024 VDM Digital Agency. All rights reserved.
