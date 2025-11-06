# TravelTogether - User Guide

## 🚀 Starting the App

### On Chrome (Web):
```bash
flutter run -d chrome
```

### On Windows Desktop:
```bash
flutter run -d windows
```

### On Android/iOS:
```bash
flutter run
```

---

## 📱 How to Use the App

### 1. **Interactive Map (Carte Interactive)**

**Location:** Bottom Navigation → "Lieux" tab

**Features:**
- View all your saved places on Google Maps
- **Add a new place:**
  - Tap anywhere on the map, OR
  - Click the ➕ button (bottom right)
  - Fill in:
    - Name of the place
    - Type (Museum, Monument, Restaurant, Hotel, Park, Other)
    - Drag the marker or tap to set location
    - Check "Marquer comme favori" to mark as favorite
  - Click "Enregistrer" to save

- **View places:**
  - Red markers = Favorite places
  - Blue markers = Regular places
  - Tap a marker to see name and type

- **Refresh:** Click the refresh icon (🔄) in the top right

---

### 2. **Travel Journal (Carnet de Voyage)**

**Location:** Bottom Navigation → "Journal" tab

**Features:**
- View all your journal entries in a feed
- Entries are sorted by date (newest first)

**Create a new entry:**
1. Click the ➕ button (bottom right)
2. Fill in:
   - **Titre** (Title) - Required
   - **Contenu** (Content) - Required
   - **Lieu** (Location) - Required
   - **Date** - Tap to select date
   - **Photo** - Click "Ajouter une photo" to add an image (optional)
3. Click "Enregistrer" to save

**Edit an entry:**
- Tap any journal entry card
- Modify the fields
- Click "Enregistrer" to update

**Delete an entry:**
- Open an entry
- Click the 🗑️ delete icon in the top right
- Confirm deletion

---

### 3. **Navigation**

**Bottom Navigation Bar:**
- **Groupes** - Placeholder (future feature)
- **Lieux** - Interactive Map
- **Journal** - Travel Journal
- **Dépenses** - Placeholder (future feature)
- **Profil** - Placeholder (future feature)

---

## 💡 Tips

1. **First Time Setup:**
   - The app starts with an empty map (default location: Paris, France)
   - Add your first place to get started!

2. **Adding Places:**
   - You can add places by tapping directly on the map
   - The marker is draggable - move it to adjust the exact location

3. **Favorites:**
   - Mark important places as favorites
   - They'll appear in red on the map for easy identification

4. **Journal Entries:**
   - Add photos to make your journal more memorable
   - Photos are stored locally on your device

5. **Data Storage:**
   - **Web:** Data is stored in browser localStorage
   - **Mobile/Desktop:** Data is stored in SQLite database

---

## 🔧 Troubleshooting

**Map not showing?**
- Make sure you have a Google Maps API key configured
- Check your internet connection
- Verify API key in `android/app/src/main/AndroidManifest.xml` (Android) or `ios/Runner/AppDelegate.swift` (iOS)

**Can't add photos?**
- On web: Use the file picker to select images
- On mobile: Grant camera/storage permissions when prompted

**Data not saving?**
- Check browser console for errors (web)
- Ensure app has storage permissions (mobile)

---

## 🎯 Quick Start Checklist

- [ ] App is running in Chrome
- [ ] Navigate to "Lieux" tab
- [ ] Add your first place on the map
- [ ] Navigate to "Journal" tab
- [ ] Create your first journal entry
- [ ] Add a photo to your journal entry
- [ ] Explore the app!

Enjoy planning your trips with TravelTogether! 🗺️✈️

