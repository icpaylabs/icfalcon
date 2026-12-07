import Array "mo:core/Array";

module {
  public func where<T>(items : [T], predicate : T -> Bool) : [T] {
    Array.filter(items, predicate);
  };
  public func first<T>(items : [T], predicate : T -> Bool) : ?T {
    Array.find(items, predicate);
  };
  public func count<T>(items : [T], predicate : T -> Bool) : Nat {
    var total : Nat = 0;
    for (item in items.values()) {
      if (predicate(item)) {
        total += 1;
      };
    };
    total;
  };
};
