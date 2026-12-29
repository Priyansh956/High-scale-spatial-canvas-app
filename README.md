# Spatial Canvas

[![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter)](https://flutter.dev)
[![Node.js](https://img.shields.io/badge/Node.js-Express-339933?logo=nodedotjs&logoColor=white)](https://expressjs.com)
[![MongoDB](https://img.shields.io/badge/MongoDB-2d_index-47A248?logo=mongodb&logoColor=white)](https://www.mongodb.com/docs/manual/core/indexes/index-types/geospatial/2d/)

Spatial Canvas is a large, zoomable canvas for exploring and rearranging thousands of objects. Think of a map or an online whiteboard: you pan around, zoom in, select shapes and drag them, and every move is saved.

The canvas holds 10,000 shapes on a 20,000 × 20,000 plane. Loading and drawing all of them at once would be slow, so the app only fetches and draws what's on screen.

## What you can do

- **Explore:** pan and pinch to zoom across the whole canvas
- **See the big picture:** zoom far out and nearby objects merge into clusters with a count
- **Select:** tap a shape, or turn on multi-select to pick several
- **Move:** drag one shape or a whole selection, and see it move instantly
- **Recover from errors:** if a move can't be saved, the shape returns to where it was

An on-screen FPS counter shows how smoothly the canvas is drawing.

**Try it on Android:** [download the latest APK](https://github.com/Priyansh956/High-scale-spatial-canvas-app/releases/latest). The first load can take about a minute while the server wakes up.

## How it works

```mermaid
flowchart LR
  A[Pan or zoom] --> B[Wait 250 ms]
  B --> C{Zoomed far out?}
  C -->|No| D[Fetch objects in view]
  C -->|Yes| E[Fetch clusters]
  D --> F[(MongoDB 2d index)]
  E --> F
  D --> G[Client quadtree]
  G --> H[Draw and hit-test]
  E --> H
```

- **Fetch only what's visible.** The app sends the visible area, plus a 30% margin, and a MongoDB `2d` index finds the objects inside it.
- **Don't flood the server.** Requests wait until you stop moving for 250 ms, and late responses from an earlier view are ignored.
- **Draw on one surface.** Everything is painted by a single Flutter `CustomPainter`, not one widget per object.
- **Search quickly on the device.** A quadtree finds the objects to draw and the shape under your finger without checking every one.
- **Update first, save after.** Shapes move on screen straight away. The new position is saved when you let go, and undone if saving fails.

[ARCHITECTURE.md](ARCHITECTURE.md) covers the design decisions and trade-offs in more depth.

## Tech stack

| Part | Technology |
|---|---|
| App | Flutter, Dart, `CustomPainter` |
| API | Node.js, Express |
| Database | MongoDB with Mongoose |
| Tooling | Docker Compose, GitHub Actions, Render |

## API

| Method | Route | Purpose |
|---|---|---|
| GET | `/api/health` | Check that the server is running |
| GET | `/api/objects` | Objects inside an area: `minX`, `minY`, `maxX`, `maxY` |
| GET | `/api/objects/clusters` | Clusters inside an area: the same values, plus `gridSize` |
| PATCH | `/api/objects/:id` | Move an object: `{ "x": 120, "y": -40 }` |

Coordinates run from -10,000 to 10,000 on both axes.

## Run it locally

You need [Docker](https://www.docker.com/) and the [Flutter SDK](https://flutter.dev/) (Dart 3.10.7 or later).

**1. Start the API and database**

```bash
git clone https://github.com/Priyansh956/High-scale-spatial-canvas-app.git
cd High-scale-spatial-canvas-app
docker compose up --build -d
docker compose exec api npm run seed
```

The last command replaces any existing objects with 10,000 random ones. Check that it worked:

```bash
curl "http://localhost:4000/api/objects?minX=-1000&minY=-1000&maxX=1000&maxY=1000"
```

**2. Run the app**

```bash
cd frontend/spatial_canvas_app
cp .env.example .env
flutter pub get
flutter run
```

Set `API_BASE_URL` in `.env` to match where the app runs:

| Running on | `API_BASE_URL` |
|---|---|
| Desktop, web or iOS simulator | `http://localhost:4000` |
| Android emulator | `http://10.0.2.2:4000` |
| Physical phone on the same Wi-Fi | `http://<your computer's IP>:4000` |

## Project structure

```text
backend/
  index.js               Server entry point
  src/controllers/       Viewport, cluster and move logic
  src/models/            Object schema and 2d index
  src/scripts/seed.js    Creates 10,000 objects
frontend/spatial_canvas_app/lib/
  canvas/                Painter, quadtree and viewport maths
  screens/               Canvas screen and gestures
  services/              API client
  widgets/               FPS counter, loading and error states
```

## Limitations

- One response returns at most 2,000 objects, so a wide view can miss some until you zoom in or it switches to clusters.
- Each dragged shape is saved with its own request, so moving a large selection sends many at once.
- There are no user accounts or live updates between devices.
