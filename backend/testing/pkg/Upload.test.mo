import Array "mo:core/Array";
import Nat "mo:core/Nat";
import Test "mo:pkg/test/test";
import Upload "mo:pkg/upload/upload";

module {
  public func run() : ?Text {
    let u = Upload.create("up-1");
    let b0 = [Nat.toNat8(1), Nat.toNat8(2)].toBlob();
    let b1 = [Nat.toNat8(3), Nat.toNat8(4), Nat.toNat8(5)].toBlob();
    let b2 = [Nat.toNat8(6)].toBlob();

    // 1. Out-of-order parallel chunk arrival
    Upload.addPart(u, 2, b2);
    Upload.addPart(u, 0, b0);
    Upload.addPart(u, 1, b1);

    switch (Test.assertTrue(Upload.partCount(u) == 3)) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(u.totalBytes == 6)) { case (?e) return ?e; case (null) {} };
    switch (Test.assertTrue(Upload.hasPart(u, 1) and not Upload.hasPart(u, 99))) {
      case (?e) return ?e; case (null) {};
    };

    // 2. Sorted retrieval by index
    let ordered = Upload.listParts(u);
    switch (Test.assertTrue(ordered[0].index == 0 and ordered[1].index == 1 and ordered[2].index == 2)) {
      case (?e) return ?e; case (null) {};
    };
    switch (Upload.getPart(u, 1)) {
      case (?got) { switch (Test.assertTrue(got == b1)) { case (?e) return ?e; case (null) {} } };
      case (null) return ?("missing part 1");
    };

    // 3. Re-upload / overwrite same chunk index adjusts totalBytes cleanly
    let b1New = [Nat.toNat8(9), Nat.toNat8(10)].toBlob();
    Upload.addPart(u, 1, b1New);
    switch (Test.assertTrue(Upload.partCount(u) == 3 and u.totalBytes == 5)) {
      case (?e) return ?e; case (null) {};
    };

    // 4. Completion flag
    Upload.markComplete(u);
    switch (Test.assertTrue(u.complete)) { case (?e) return ?e; case (null) {} };

    // 5. Batch 500 x 4 KB chunks (2 MB) in O(log N) per chunk
    let bulk = Upload.create("up-bulk");
    let chunk4k = Array.tabulate<Nat8>(4096, func(n : Nat) : Nat8 { Nat.toNat8(n % 256) }).toBlob();
    var i : Nat = 0;
    while (i < 500) {
      Upload.addPart(bulk, i, chunk4k);
      i += 1;
    };
    switch (Test.assertTrue(Upload.partCount(bulk) == 500 and bulk.totalBytes == 2_048_000)) {
      case (?e) return ?e; case (null) {};
    };

    null;
  };
};
