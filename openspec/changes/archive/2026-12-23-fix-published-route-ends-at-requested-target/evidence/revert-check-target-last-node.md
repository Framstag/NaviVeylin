# Evidence — task 2.3: revert-check of the last-node-only offset rule (2026-12-23)

New invariant: `RouteTargetNodeDistanceMeters` leaves every earlier description node's cumulative
distance unchanged and adds the approach only to the last node. The named case is
`The offset leaves earlier nodes unchanged and adds the approach to the last node` in
`Tests/src/RouteTargetTest.cpp`.

Single mutation applied to `libosmscout-client-java/src/route_target.h`: drop the
`nodeIndex + 1 != nodeCount` condition so the offset adds the approach to every node:

```
-  if (nodeCount == 0 || nodeIndex + 1 != nodeCount) {
+  if (nodeCount == 0) {
     return nodeDistanceMeters;
   }
```

Red run of the named case:

```
$ meson test -C hostbuild "Check route target" --verbose
1/1 libosmscout:Check route target RUNNING
The offset leaves earlier nodes unchanged and adds the approach to the last
../Tests/src/RouteTargetTest.cpp:90: FAILED:
  REQUIRE( naviveylin::RouteTargetNodeDistanceMeters(0,nodeCount,0.0,approach)==0.0 )
1/1 libosmscout:Check route target FAIL            0.01s   exit status 42
Ok:                0
Fail:              1
```

The mutation was restored (the header again carries `nodeCount == 0 || nodeIndex + 1 != nodeCount`),
rebuilt, and the same case re-run green:

```
$ meson test -C hostbuild "Check route target" --verbose
1/1 libosmscout:Check route target RUNNING
All tests passed (20 assertions in 5 test cases)
1/1 libosmscout:Check route target OK              0.01s
Ok:                1
Fail:              0
```
