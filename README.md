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
    const timezone = globals.get("timezone").?.string;
    std.debug.print("timezone={s}\n", .{timezone});

    const applications = parsed.value.object.get("Application").?.array.items;
    const primary = applications[0].object.get("service").?.string;
    std.debug.print("primary service={s}\n", .{primary});

    const hosts = parsed.value.object.get("Host").?.array.items;
    const backup = hosts[1].object.get("hostname").?.string;
    std.debug.print("backup host={s}\n", .{backup});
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
str timezone: UTC  # this is a global config setting

Application:       # schema defined first, followed by instance creation
  str service:
  str profile:
  str command: start_app {service}.{profile} -p {port.number}
  Host host:
  Port port: Port(http_web)  # reference to Port instance defined below
  - service: webserver, profile: primary, host: Host(prod-01-us)
  - service: webserver, profile: backup,  host: Host(prod-02-us)
  - service: database,  profile: mysql,   host: Host(prod-02-us), port: Port(http_mysql)

Host:
 *str hostname:  # star character (*) used as reference primary key
  int cores:
  bool hyperthreaded: true
  str os: Debian
  - prod-01-us, cores: 64, hyperthreaded: false
  - prod-02-us, cores: 32, os: Fedora

Port:
 *str name:
  int number:
  - http_web,   80  # can skip field keys when obvious
  - http_mysql, 3306
```
