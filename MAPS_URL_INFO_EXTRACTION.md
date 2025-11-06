# Information Extractable from Maps URLs

## Current Implementation (Using OpenStreetMap)

### From Coordinates (Current Method):
When you tap on the map, we extract:

#### 1. **Basic Information (Nominatim API)**
- ✅ **Place Name** - Official name of the location
- ✅ **Address** - Full address (road, house number, city, postcode)
- ✅ **Place Type** - Category (tourism, amenity, shop, historic)
- ✅ **OSM ID** - OpenStreetMap identifier

#### 2. **Detailed Information (Overpass API)**
- ✅ **Name** - Official name
- ✅ **Wikipedia Link** - Link to Wikipedia article
- ✅ **Wikidata ID** - Structured data identifier
- ✅ **Type/Category** - More specific categorization
- ✅ **Description** - Short description from OSM
- ✅ **Website** - Official website URL
- ✅ **Phone Number** - Contact phone
- ✅ **Opening Hours** - Business hours (if available)

#### 3. **Rich Content (Wikipedia API)**
- ✅ **Wikipedia Description** - Full article summary/extract
- ✅ **Images** - Photos from Wikipedia page
- ✅ **Additional Context** - Historical/cultural information

---

## What Could Be Extracted from Maps URLs

### Google Maps URLs

If you provide a Google Maps URL, we could extract:

#### From URL Parsing:
- **Coordinates** (lat/lng) - From URL parameters
- **Place Name** - From URL path
- **Place ID** - Unique Google identifier
- **Zoom Level** - Map zoom level

#### From Google Places API (requires API key):
- ✅ **Name** - Official place name
- ✅ **Address** - Formatted address
- ✅ **Phone Number** - Contact phone
- ✅ **Website** - Official website
- ✅ **Rating** - Average user rating (0-5 stars)
- ✅ **Review Count** - Number of reviews
- ✅ **Price Level** - Cost indicator (1-4)
- ✅ **Opening Hours** - Detailed schedule
- ✅ **Photos** - Multiple high-quality photos
- ✅ **Reviews** - User reviews and ratings
- ✅ **Categories** - Business types/categories
- ✅ **Plus Code** - Short location code
- ✅ **International Phone** - Formatted phone number
- ✅ **Business Status** - Open/Closed status
- ✅ **Reservable** - Whether reservations are available
- ✅ **Serves Breakfast/Lunch/Dinner** - Meal service info
- ✅ **Wheelchair Accessible** - Accessibility info
- ✅ **Payment Methods** - Accepted payment types

### OpenStreetMap URLs

From OSM URLs, we can extract:

#### From URL:
- **OSM ID** - Node/Way/Relation ID
- **Coordinates** - Lat/lng
- **Zoom Level** - Map zoom

#### From OSM Data (already implemented):
- ✅ All the information listed in "Current Implementation" above
- Plus additional OSM tags like:
  - **Email** - Contact email
  - **Social Media** - Facebook, Instagram, Twitter links
  - **Capacity** - Seating/room capacity
  - **Access** - Accessibility information
  - **Parking** - Parking availability
  - **WiFi** - WiFi availability
  - **Outdoor Seating** - Outdoor seating availability
  - **Takeaway** - Takeaway service
  - **Delivery** - Delivery service
  - **Cuisine** - Type of cuisine (for restaurants)
  - **Diet Options** - Vegetarian, vegan, etc.
  - **Stars** - Hotel/restaurant rating
  - **Rooms** - Number of rooms (hotels)
  - **Beds** - Number of beds
  - **Check-in/Check-out** - Times for hotels

### Apple Maps URLs

Similar to Google Maps:
- **Coordinates** - From URL
- **Place Name** - From URL
- **Place ID** - Apple Maps identifier
- **Rich Place Data** - Via Apple Maps API (requires API key)

---

## Comparison: Current vs. Potential

### Currently Extracted:
| Information | Source | Status |
|------------|--------|--------|
| Name | Nominatim/Overpass | ✅ |
| Address | Nominatim | ✅ |
| Type/Category | Nominatim/Overpass | ✅ |
| Description | Wikipedia/OSM | ✅ |
| Images | Wikipedia | ✅ |
| Website | Overpass | ✅ |
| Phone | Overpass | ✅ |
| Opening Hours | Overpass | ✅ |
| Wikipedia Link | Overpass | ✅ |

### Could Be Extracted (with Maps URL):
| Information | Source | Status |
|------------|--------|--------|
| Rating/Reviews | Google Places API | ❌ (requires API key) |
| Price Level | Google Places API | ❌ (requires API key) |
| Multiple Photos | Google Places API | ❌ (requires API key) |
| Business Status | Google Places API | ❌ (requires API key) |
| Accessibility Info | OSM/Google | ⚠️ (partial) |
| Social Media Links | OSM | ⚠️ (if available) |
| Cuisine Type | OSM/Google | ⚠️ (partial) |
| Payment Methods | Google Places API | ❌ (requires API key) |

---

## Implementation Options

### Option 1: Parse Maps URLs to Extract Coordinates
- Extract lat/lng from Google Maps/Apple Maps URLs
- Use existing OpenStreetMap services
- **Pros**: No API key needed, free
- **Cons**: Limited to OSM data

### Option 2: Use Google Places API
- Parse Place ID from Google Maps URL
- Query Google Places API for rich data
- **Pros**: Very rich data, high-quality photos, reviews
- **Cons**: Requires API key, usage limits, costs money

### Option 3: Hybrid Approach (Recommended)
- Parse URL to get coordinates
- Use OSM for basic info (free)
- Optionally use Google Places API for enhanced data (if API key provided)
- **Pros**: Best of both worlds
- **Cons**: More complex implementation

---

## Example: What We Could Extract from a Google Maps URL

**URL**: `https://www.google.com/maps/place/Eiffel+Tower/@48.8584,2.2945,15z`

**Extracted Data**:
```json
{
  "name": "Eiffel Tower",
  "coordinates": { "lat": 48.8584, "lng": 2.2945 },
  "placeId": "ChIJD7fiBh9u5kcRYJSMaMOCCwQ",
  "address": "Champ de Mars, 5 Avenue Anatole France, 75007 Paris, France",
  "phone": "+33 1 44 11 23 23",
  "website": "https://www.toureiffel.paris/",
  "rating": 4.6,
  "reviewCount": 156789,
  "photos": [
    "https://maps.googleapis.com/maps/api/place/photo?maxwidth=400&photo_reference=...",
    // Multiple photos
  ],
  "openingHours": {
    "openNow": true,
    "weekdayText": [
      "Monday: 9:00 AM – 11:45 PM",
      "Tuesday: 9:00 AM – 11:45 PM",
      // ...
    ]
  },
  "reviews": [
    {
      "author": "John Doe",
      "rating": 5,
      "text": "Amazing view!",
      "time": "2 weeks ago"
    },
    // More reviews
  ],
  "priceLevel": 2,
  "types": ["tourist_attraction", "point_of_interest", "establishment"]
}
```

---

## Recommendation

For your app, I recommend:

1. **Keep current OSM-based approach** - It's free and works well
2. **Add URL parsing** - Allow users to paste Google Maps URLs
3. **Extract coordinates** - Parse lat/lng from URL
4. **Use existing OSM services** - Get rich data without API keys
5. **Optional enhancement** - Add Google Places API support if you get an API key later

This gives you the best balance of functionality and cost-effectiveness!

