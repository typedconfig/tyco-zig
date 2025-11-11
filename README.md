## Tyco Zig Binding

Thin Zig wrapper over `libtyco_c`. Provides `loadFile` / `loadString` utilities returning
`std.json.Value`, and a test runner that validates against the canonical suite.

### Requirements

1. Build the shared C library:
   ```bash
   cd ../tyco-c
   cmake -S . -B build
   cmake --build build
   ```
2. Have `zig 0.14.x` available.

### Build & Test

```bash
cd tyco-zig
zig build test
```

### Quick Start

Each binding includes the canonical configuration under `tyco/example.tyco`
([view on GitHub](https://github.com/typedconfig/tyco-zig/blob/main/tyco/example.tyco)). Load it
from Zig as follows:

```zig
const std = @import("std");
const tyco = @import("main.zig");

pub fn main() !void {
   var gpa = std.heap.GeneralPurposeAllocator(.{}){};
   defer std.debug.assert(gpa.deinit() == .ok);
    const allocator = gpa.allocator();

    var parsed = try tyco.loadFile(allocator, "tyco/example.tyco");
    defer parsed.deinit();

    const globals = parsed.value.object;
    const env = globals.get("environment").?.string;
    std.debug.print("environment={s}\n", .{env});

    const databases = parsed.value.object.get("Database").?.array.items;
    const primary = databases[0].object.get("host").?.string;
    std.debug.print("primary DB host={s}\n", .{primary});
}
```

Save that snippet as `print_example.zig` in `tyco-zig/` and run:

```bash
zig build-exe print_example.zig -I../tyco-c/include -L../tyco-c/build -ltyco_c
LD_LIBRARY_PATH=../tyco-c/build ./print_example
```

The `LD_LIBRARY_PATH` bit ensures Zig can find `libtyco_c.so` at runtime.

### Example Tyco File

```
tyco/example.tyco
```

```tyco
# Global configuration with type annotations
str environment: production
bool debug: false
int timeout: 30

# Database configuration struct
Database:
 *str name:           # Primary key field (*)
  str host:
  int port:
  str connection_string:
  # Instances
  - primary, localhost,    5432, "postgresql://localhost:5432/myapp"
  - replica, replica-host, 5432, "postgresql://replica-host:5432/myapp"

# Server configuration struct  
Server:
 *str name:           # Primary key for referencing
  int port:
  str host:
  ?str description:   # Nullable field (?) - can be null
  # Server instances
  - web1,    8080, web1.example.com,    description: "Primary web server"
  - api1,    3000, api1.example.com,    description: null
  - worker1, 9000, worker1.example.com, description: "Worker number 1"

# Feature flags array
str[] features: [auth, analytics, caching]
```
