# Specification: Paper-Style Textured Mesh Viewer

## Requirements

### Requirement: Textured 3D Mesh Representation
The page must be modeled as a discrete 2D grid of triangles with $32$ horizontal segments and $6$ vertical segments. Each vertex must retain static $(u, v)$ texture coordinates mapped to the page texture image.

#### Scenario: Mesh vertex initialization
- **Given** a page dimensions of width $W$ and height $H$
- **When** `PageMeshBuilder.buildGrid(32, 6, W, H)` is invoked
- **Then** $(32+1) \times (6+1) = 231$ vertices are generated with $(u, v) \in [0, 1] \times [0, 1]$
- **And** $32 \times 6 \times 2 = 384$ triangles are indexed in clockwise order.

### Requirement: 2D Pointer-Driven Fold Physics
Fold geometry must be parameterized by the 2D touch position $(x, y)$, computing dynamic fold line orientation and curl radius rather than relying strictly on a 1D horizontal ratio.

#### Scenario: Diagonal corner pull
- **Given** the user drags from the top-right corner $(W, 0)$ toward the center
- **When** pointer updates with non-zero $y$ offset
- **Then** the fold line tilts proportionally, producing a natural diagonal fold crease.

### Requirement: Hardware-Accelerated Draw Call
The deformed 3D mesh must be projected to 2D and rendered using `dart:ui.Vertices` via `Canvas.drawVertices()` with separate front-face and back-face texture passes.

#### Scenario: Face culling and back-face orientation
- **Given** the turning leaf passes past 90 degrees
- **When** triangles face away from the camera ($z$-normal points backward)
- **Then** the back-face texture is mapped with non-mirrored coordinate alignment.
