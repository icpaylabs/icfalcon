import Array "mo:core/Array";

module {
  public func chunk(data : [Nat8], size : Nat) : [[Nat8]] {
    if (size == 0 or data.size() == 0) return [];
    let nChunks = (data.size() + size - 1) / size;
    Array.tabulate<[Nat8]>(nChunks, func(c : Nat) : [Nat8] {
      let start = c * size;
      let end = if (start + size > data.size()) data.size() else start + size;
      data.sliceToArray(start, end);
    });
  };
  public func join(chunks : [[Nat8]]) : [Nat8] {
    Array.flatten<Nat8>(chunks);
  };
};
