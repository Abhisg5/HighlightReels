# HighlightReels 🎬

Automatically turn your week into a short, TikTok/IG-style highlight reel using your photos, videos, health data, and calendar events, with AI-generated narrative and captions.

## Features

✨ **Automatic Reel Generation**
- Weekly automatic highlight reel creation
- AI-powered narrative and captions
- Smart media selection based on context

📸 **Media Integration**
- Photos and videos from your library
- Screenshots detection
- Health data (steps, workouts)
- Calendar events

🎨 **Social Features**
- Follow friends and see their reels
- User search and discovery
- Share to Instagram, TikTok, and more
- Push notifications when reels are ready

## Architecture

Built with:
- **SwiftUI** for modern, declarative UI
- **MVVM** architecture pattern
- **Swift Concurrency** (async/await)
- **Protocol-oriented design** for easy service swapping

### Core Services
- `BackendService`: User data, reels, social features
- `AuthService`: Phone-based authentication
- `SMSService`: SMS verification (Twilio)
- `PhotoLibraryService`: Photo/video access
- `HealthDataService`: Health data integration
- `CalendarService`: Calendar integration
- `AIStoryService`: AI narrative generation
- `VideoCompositionService`: Video editing
- `PushNotificationService`: Push notifications
- `CacheService`: Local caching

## Getting Started

### Prerequisites
- Xcode 15.0+
- iOS 17.0+
- Swift 5.9+

### Installation

1. Clone the repository
2. Open `Highlights.xcodeproj` in Xcode
3. Configure backend services (see `PRODUCTION_SETUP.md`)
4. Build and run

### Development Mode

The app uses mock services by default for development:
- `MockBackendService`: In-memory backend
- `MockSMSService`: Console logging for SMS codes
- `MockAIStoryService`: Sample narratives

## Configuration

See `PRODUCTION_SETUP.md` for production configuration:
- Backend setup (Firebase or custom)
- SMS verification (Twilio)
- AI service integration
- Push notifications
- Video storage

## Project Structure

```
Highlights/
├── Models/              # Data models
├── Services/           # Business logic services
├── ViewModels/         # View models (MVVM)
├── Views/              # SwiftUI views
├── Utilities/          # Helper utilities
└── Tests/              # Unit tests
```

## Permissions

The app requires:
- **Photos**: Access to photos and videos
- **Health**: Steps and workout data
- **Calendar**: Event information
- **Notifications**: Push notifications for reel ready

## Testing

Run unit tests:
```bash
xcodebuild test -scheme Highlights -destination 'platform=iOS Simulator,name=iPhone 15'
```

## License

Copyright © 2025 HighlightReels. All rights reserved.

## Support

For setup help, see `PRODUCTION_SETUP.md`.
For issues, contact: support@highlightreel.com

