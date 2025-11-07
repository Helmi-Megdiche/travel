# TravelTogether App - Maps & Search Implementation Summary

## Overview
This document explains the comprehensive maps and search functionality implemented in the TravelTogether Flutter app, including location detection, place search, category-based filtering, and country-based prioritization.

## Core Features Implemented

### 1. Location Detection & Display
- **Current Location Detection**: Uses `geolocator` package to detect user's current location
- **Location Marker**: Displays a green location marker on the map when location is detected
- **Automatic Map Centering**: Map automatically centers on user's location with zoom level 15
- **Manual Location Button**: Floating action button to manually trigger location detection
- **Visual Feedback**: Green icon when location is detected, grey when not detected
- **Error Handling**: User-friendly error messages for location permission issues
rr
### 2. Place Search System

#### Search Architecture
- **Dual Search Strategy**: 
  - **Overpass API** for category-based searches (restaurants, coffee shops, hotels, etc.)
  - **Nominatim API** for general text searches (place names, addresses)
- **Smart Query Detection**: Automatically detects if search is category-based or general
- **Fallback Mechanism**: Falls back to Nominatim if category search returns no results

#### Category-Based Search
The system recognizes and searches for:
- **Restaurants**: "restaurant", "resto", "food", "dining", "eat", "meal"
- **Coffee Shops**: "coffee", "café", "cafe", "espresso", "latte", "cappuccino"
- **Hotels**: "hotel", "lodging", "accommodation", "stay"
- **Bars/Pubs**: "bar", "pub", "nightclub", "club"
- **Shopping**: "shop", "store", "mall", "market"
- **Gas Stations**: "gas", "fuel", "petrol", "station"
- **Pharmacies**: "pharmacy", "drugstore", "pharmacie"
- **Banks/ATMs**: "bank", "atm", "banque"
- **Medical**: "hospital", "clinic", "medical", "doctor"

#### Search Process Flow
1. User types in search bar
2. System detects category keywords (if any)
3. If category detected:
   - Uses Overpass API to search within 5km radius
   - Queries OSM tags (amenity, tourism, shop)
   - Returns all matching places regardless of name
4. If no category or category search fails:
   - Uses Nominatim API for general search
   - Searches by place name and address
5. Results are filtered and sorted

### 3. Country-Based Filtering & Prioritization

#### Country Detection
- **User Country Caching**: Caches user's country on location detection to avoid repeated API calls
- **Reverse Geocoding**: Uses Nominatim reverse geocoding to get country from coordinates
- **Background Fetching**: Country is fetched in background when location is detected

#### Filtering Logic
1. **Country Separation**: Separates results into:
   - Same country places (user's country)
   - Other countries places
2. **Distance Sorting**: Sorts each group by distance from user location
3. **Prioritized Results**:
   - Up to 8 results from user's country (closest first)
   - Up to 2 results from other countries (closest first)
   - Total of up to 10 results displayed

### 4. Distance-Based Filtering

#### Distance Calculation
- Uses `Geolocator.distanceBetween()` for accurate distance calculation
- Calculates distance from user's current location (or map center as fallback)
- Stores distance in place metadata for display

#### Sorting Strategy
- All results sorted by distance (closest first)
- Within same country: closest places prioritized
- Within other countries: closest places prioritized
- Ensures most relevant results appear first

### 5. Performance Optimizations

#### Debouncing
- **300ms Debounce**: Waits 300ms after user stops typing before searching
- **Cancellation**: Cancels previous search if user continues typing
- **Reduced API Calls**: Prevents excessive API requests

#### Caching
- **Country Caching**: Caches user's country to avoid repeated reverse geocoding
- **Pre-fetching**: Fetches country in background when location is detected
- **Reuse**: Uses cached country for all subsequent searches

#### UI/UX Improvements
- **Loading States**: Shows loading indicator during search
- **Result Hiding**: Hides results during filtering to prevent flickering
- **Smooth Transitions**: Results appear only after filtering is complete
- **No Visual Jitter**: Users don't see intermediate filtering steps

### 6. Search UI Components

#### Search Bar
- **Real-time Search**: Searches as user types (with debouncing)
- **Clear Button**: X button to clear search
- **Placeholder**: "Rechercher un lieu..." (Search a place...)
- **Material Design**: Modern, rounded design with elevation

#### Search Results
- **Dropdown Display**: Results appear below search bar
- **Loading Indicator**: Shows spinner while searching
- **Result Cards**: Each result shows:
  - Location icon
  - Place name (bold)
  - Address (subtitle, truncated)
- **Tap to Select**: Tapping a result centers map and opens add stop dialog

### 7. Place Information Enrichment

#### Data Sources
- **Nominatim**: Basic place info, address, country
- **Overpass API**: Detailed OSM tags (amenity, tourism, shop)
- **Wikipedia API**: Descriptions and images (when available)

#### Extended Information
Each place can include:
- **Contact**: Email, website, phone
- **Social Media**: Facebook, Instagram, Twitter
- **Practical Info**: Opening hours, capacity, parking, WiFi
- **Restaurant Info**: Cuisine, dietary options
- **Hotel Info**: Rooms, beds, check-in/out times
- **Coordinates**: Latitude, longitude for map display

### 8. Integration with Day Planner

#### Add Stop Feature
- **Map Tap**: User can tap map to add a stop
- **Search Selection**: User can select from search results
- **Auto-fill**: Selected place auto-fills name and description
- **Category Suggestion**: Suggests category based on place type
- **Rich Info Display**: Shows available contact, practical, and hotel info

## Technical Implementation Details

### Key Files
- `lib/services/place_search_service.dart`: Core search service
- `lib/screens/add_day_plan_screen.dart`: Search UI and integration
- `lib/services/routing_service.dart`: Route calculation (separate feature)

### APIs Used
1. **Nominatim (OpenStreetMap)**
   - Search: `https://nominatim.openstreetmap.org/search`
   - Reverse Geocoding: `https://nominatim.openstreetmap.org/reverse`
   - Purpose: General search, address lookup, country detection

2. **Overpass API**
   - Endpoint: `https://overpass-api.de/api/interpreter`
   - Purpose: Category-based searches, detailed OSM tag queries

3. **Wikipedia API**
   - Endpoint: `https://en.wikipedia.org/api/rest_v1/page`
   - Purpose: Place descriptions and images

### Data Flow
```
User Types Query
    ↓
Debounce (300ms)
    ↓
Detect Category Keywords
    ↓
Category Found? → Yes → Overpass API Search
    ↓                    ↓
    No                  Results Found?
Nominatim Search            ↓
    ↓                    Yes → Use Results
    ↓                    No → Fallback to Nominatim
    ↓
Get User Country (cached)
    ↓
Calculate Distances
    ↓
Separate by Country
    ↓
Sort by Distance
    ↓
Filter & Prioritize
    ↓
Display Results
```

### State Management
- Uses `StatefulWidget` with `setState` for UI updates
- Manages search state: `_isSearching`, `_showSearchResults`, `_searchResults`
- Caches location and country: `_currentLocation`, `_cachedUserCountry`
- Debounce timer: `_searchDebounceTimer`

### Error Handling
- Location permission errors: User-friendly messages
- API errors: Graceful fallbacks
- Network errors: Silent handling with empty results
- Invalid coordinates: Validation and skipping

## User Experience Features

### Search Experience
- **Fast**: Debouncing and caching reduce wait time
- **Relevant**: Country and distance filtering prioritize local results
- **Comprehensive**: Finds places by name, category, or type
- **Smooth**: No flickering or visible intermediate states

### Location Experience
- **Automatic**: Detects location on screen load
- **Visual**: Clear marker shows current location
- **Manual**: Button to re-center on location
- **Feedback**: Clear indicators for location status

### Results Experience
- **Prioritized**: Local results appear first
- **Sorted**: Closest places first within each group
- **Limited**: Top 10 results to avoid overwhelming
- **Informative**: Shows name and address for each result

## Future Enhancement Possibilities

1. **Search History**: Remember recent searches
2. **Favorites**: Save frequently searched places
3. **Filters**: Additional filters (price, rating, etc.)
4. **Suggestions**: Auto-complete suggestions
5. **Voice Search**: Voice input for search
6. **Offline Search**: Cache popular searches for offline use
7. **Map Clustering**: Group nearby markers for better performance
8. **Route Integration**: Show route to selected place

## Summary

The maps and search system provides a comprehensive, Google Maps-like experience with:
- ✅ Smart category-based search
- ✅ Country-aware filtering
- ✅ Distance-based prioritization
- ✅ Performance optimizations (debouncing, caching)
- ✅ Rich place information
- ✅ Smooth user experience
- ✅ Error handling and fallbacks

The implementation uses multiple APIs strategically to provide the best search results while maintaining good performance and user experience.

