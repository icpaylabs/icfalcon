import Iter "mo:core/Iter";
import Map "mo:core/Map";
import Set "mo:core/Set";
import Text "mo:core/Text";

module {
  public type Index = Map.Map<Text, Set.Set<Text>>;
  public func empty() : Index { Map.empty() };
  public func add(idx : Index, field : Text, value : Text, id : Text) : () {
    let key = field # ":" # value;
    switch (Map.get(idx, Text.compare, key)) {
      case (?bucket) { Set.add(bucket, Text.compare, id) };
      case (null) {
        let bucket = Set.empty<Text>();
        Set.add(bucket, Text.compare, id);
        Map.add(idx, Text.compare, key, bucket);
      };
    };
  };
  public func lookup(idx : Index, field : Text, value : Text) : [Text] {
    switch (Map.get(idx, Text.compare, field # ":" # value)) {
      case (?bucket) { Iter.toArray<Text>(Set.values(bucket)) };
      case (null) { [] };
    };
  };
};
