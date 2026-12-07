import Array "mo:core/Array";
import Queue "mo:core/Queue";

module {
  public func chunk<T>(items : [T], size : Nat) : [[T]] {
    if (size == 0 or items.size() == 0) return [];
    let nChunks = (items.size() + size - 1) / size;
    Array.tabulate<[T]>(nChunks, func(c : Nat) : [T] {
      let start = c * size;
      let end = if (start + size > items.size()) items.size() else start + size;
      items.sliceToArray(start, end);
    });
  };
  public func unique<T>(items : [T], eq : (T, T) -> Bool) : [T] {
    let out = Queue.empty<T>();
    for (item in items.values()) {
      var seen = false;
      for (x in Queue.values(out)) {
        if (eq(x, item)) {
          seen := true;
        };
      };
      if (not seen) {
        Queue.pushBack(out, item);
      };
    };
    Queue.toArray(out);
  };
};
