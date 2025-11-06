# TravelTogether

A Flutter mobile app for planning, organizing, tracking, and sharing trips with friends, students, or colleagues.

## Features

### Core Features Implemented

- **Interactive Map (Carte Interactive)**
  - Display trip points of interest on OpenStreetMap (free, no API key required)
  - Each place has: name, type (museum, monument, etc.), and favorite status
  - Users can add new places by tapping on the map
  - Markers show favorite places in red, others in blue

- **Travel Journal (Carnet de Voyage)**
  - Create entries with title, text content, location, and date
  - Optional photo support (stored locally)
  - Feed-style display of all entries
  - Edit and delete entries

- **Bottom Navigation**
  - Groups (placeholder for future implementation)
  - Planning / Places (Map Screen)
  - Journal
  - Expenses (placeholder for future implementation)
  - Profile / Account (placeholder for future implementation)

## Technology Stack

- Flutter (latest stable version)
- SQLite for local data storage (mobile/desktop)
- SharedPreferences for web storage
- sqflite + path packages for database operations
- flutter_map + latlong2 for map display (OpenStreetMap - free, no API key needed)
- image_picker for photo selection
- intl for date formatting

## Project Structure

```
lib/
  database/
    app_database.dart          # SQLite database initialization
  models/
    place.dart                  # Place model with fromMap/toMap
    journal_entry.dart          # JournalEntry model with fromMap/toMap
  services/
    place_service.dart          # CRUD operations for places
    journal_service.dart        # CRUD operations for journal entries
  screens/
    map_screen.dart             # Interactive map with markers
    add_place_screen.dart       # Add/edit places
    journal_screen.dart         # Journal entries feed
    add_journal_entry_screen.dart # Add/edit journal entries
  widgets/
    place_card.dart             # Place display card
    journal_card.dart           # Journal entry display card
  main.dart                     # App entry point with bottom navigation
```

## Database Schema

### Table: places
- id (INTEGER PRIMARY KEY AUTOINCREMENT)
- name (TEXT)
- type (TEXT)
- latitude (REAL)
- longitude (REAL)
- isFavorite (INTEGER)

### Table: journal_entries
- id (INTEGER PRIMARY KEY AUTOINCREMENT)
- title (TEXT)
- content (TEXT)
- date (TEXT)
- location (TEXT)
- photoPath (TEXT)

## Getting Started

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. Run the app:
```bash
flutter run
```

**Note:** The map uses OpenStreetMap which is completely free and requires no API key or credit card!

## Development Notes

- The app uses MVVM-like architecture with separation of concerns
- Database operations are handled through service classes
- UI screens use FutureBuilder for async data loading
- Bottom navigation uses IndexedStack for persistent state
- Photos are stored locally using file paths

## Future Enhancements

- Groups functionality for collaborative trip planning
- Expenses tracking and splitting
- User profile and authentication
- Cloud sync for sharing trips with friends
- Social features for commenting and sharing

