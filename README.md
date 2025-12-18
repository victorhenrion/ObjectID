# ObjectID

A lightweight Swift library for generating and parsing BSON ObjectIDs.

## Installation

```swift
dependencies: [
    .package(url: "https://github.com/victorhenrion/ObjectID.git", from: "1.0.0")
],
targets: [
    .target(name: "YourApp", dependencies: ["ObjectID"])
]
```

## Usage

### Generate a new ObjectID

```swift
import ObjectID

let id = ObjectID()
print(id.string) // "507f1f77bcf86cd799439011"
```

### Parse from hex string

```swift
let id = try ObjectID("507f1f77bcf86cd799439011")
```

### Get the timestamp

```swift
let id = ObjectID()
let createdAt: Date = id.timestamp
```
