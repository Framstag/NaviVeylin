# Evidence — tasks 2.1/2.2/4.1: the target helper and its host cases (2026-12-23)

## 2.1 — the header compiles alone, warning-free

`libosmscout-client-java/src/route_target.h` carries no libosmscout include (the `route_start.h`
precedent). A translation unit that includes only the header:

```
$ cd app/src/main/cpp/libosmscout/libosmscout-client-java/src
$ printf '#include "route_target.h"\nint main(){return 0;}\n' > <scratch>/route_target_tu.cpp
$ c++ -std=c++20 -fsyntax-only -Wall -Wextra -Wpedantic -Wconversion -Wshadow -I. <scratch>/route_target_tu.cpp
header compiles clean (no warning, no error)
```

## 2.2 / 4.1 — the new cases, green

Registered in `Tests/meson.build` beside `RouteStartTest`. The five cases in
`Tests/src/RouteTargetTest.cpp`:

- `The approach of a target that is the snapped node is zero`
- `The approach is the great-circle length between the two positions`
- `A target inside the snap tolerance is not appended`
- `A target that is not a position has no approach`
- `The offset leaves earlier nodes unchanged and adds the approach to the last node`

```
$ cd app/src/main/cpp/libosmscout
$ meson test -C hostbuild "Check route target" --timeout-multiplier 2 --print-errorlogs
1/1 libosmscout:Check route target OK              0.01s

Ok:                1
Fail:              0
```

Verbose run: `All tests passed (20 assertions in 5 test cases)`. The full log is
`evidence/host-route-target.log`.
