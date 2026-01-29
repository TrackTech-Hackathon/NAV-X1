# 🛡️ NAV X: Safe Route AI
> **"Don't just arrive fast. Arrive safe."**

## 📖 Project Overview
NAV X is a next-generation navigation platform that prioritizes **passenger safety** over speed. Unlike traditional apps (Waze, Google Maps) that optimize for the shortest travel time, NAV X utilizes an **AI-driven Risk Engine** to analyze environmental hazards, accident history, and road conditions. It provides users with multiple route options, clearly labeled by risk level, empowering drivers to make informed decisions before they enter their car.

## 🚀 Key Features
* **🛡️ Multi-Route Risk Analysis:** Generates 3 distinct route options for every trip:
  * **Recommended (Green):** The safest path with the lowest cumulative risk score.
  * **Fastest (Yellow):** The standard route, often higher risk.
  * **High Risk (Orange):** Routes with known hazards or poor conditions.
* **🌧️ Dynamic Environmental Context:** The AI logic adjusts risk scores in real-time based on **Weather** (Rain/Storm) and **Time of Day** (Night/Day). A safe road at noon might be deemed "High Risk" at midnight during a storm.
* **✨ Explainable AI Insights:** We don't just give you a route; we tell you *why*. (e.g., *"This route adds 2 mins but avoids 3 high-accident intersections."*)
* **📍 User-Centric Design:** Clean, modern interface with a "Saved Locations" manager for quick access to Home, Work, and School.

## 🛠️ Technology Stack

| Component | Technology | Description |
| :--- | :--- | :--- |
| **Frontend** | **Flutter** (Dart) | Cross-platform mobile application ensuring smooth performance on Android/iOS. |
| **Backend** | **Python** (Flask) | REST API that handles route logic, geocoding, and risk calculations. |
| **Map Data** | **OpenStreetMap** (OSM) | Utilization of `flutter_map` and OSRM for real-world routing and visualization. |
| **Logic** | **Python Algorithm** | Custom heuristic algorithm simulating historical accident data and weighting risk factors. |

## 🧠 How It Works (The Architecture)
1. **Input:** User enters Start/End location + Current Weather/Time context.
2. **Routing:** The Python backend queries the **OSRM (Open Source Routing Machine)** to find all possible physical paths between the points.
3. **Risk Engine Processing:**
   * The engine iterates through every node (street segment) of the retrieved paths.
   * It applies penalties for risk factors (e.g., +20 Risk for Highways during Rain).
   * It calculates a total **Survival Score** (0-100%).
4. **Ranking:** Routes are sorted by Safety Score. The top result is flagged as "Recommended."
5. **Visualization:** Flutter renders the map with color-coded polylines (Green/Grey) and displays the "Comparison Cards" UI.

## 📸 Installation & Setup

**Prerequisites:**
* Flutter SDK
* Python 3.9+
* Android Phone (Developer Mode enabled)

### Step 1: Backend (The Brain)
```bash
cd backend
pip install flask flask-cors osmnx networkx geopy polyline
python main.py
# Server starts on [http://0.0.0.0:5000](http://0.0.0.0:5000)
