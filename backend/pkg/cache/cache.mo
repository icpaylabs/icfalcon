import Iter "mo:core/Iter";
import Map "mo:core/Map";
import Text "mo:core/Text";
import Time "mo:core/Time";

module {
  public type Entry<V> = { value : V; expiresAt : Int };
  public type Cache<V> = Map.Map<Text, Entry<V>>;

  public func empty<V>() : Cache<V> { Map.empty() };

  public func get<V>(c : Cache<V>, key : Text) : ?V {
    switch (Map.get(c, Text.compare, key)) {
      case (null) { null };
      case (?e) {
        if (Time.now() > e.expiresAt) {
          Map.remove(c, Text.compare, key);
          null;
        } else {
          ?e.value;
        };
      };
    };
  };

  public func set<V>(c : Cache<V>, key : Text, value : V, ttl : Int) : () {
    Map.add(c, Text.compare, key, { value; expiresAt = Time.now() + ttl });
  };

  public func delete<V>(c : Cache<V>, key : Text) : () {
    Map.remove(c, Text.compare, key);
  };

  public func size<V>(c : Cache<V>) : Nat {
    Map.size(c);
  };

  public func prune<V>(c : Cache<V>) : Nat {
    let now = Time.now();
    let expired = Iter.toArray<Text>(
      Iter.filterMap<(Text, Entry<V>), Text>(Map.entries(c), func((k, e) : (Text, Entry<V>)) : ?Text {
        if (now > e.expiresAt) { ?k } else { null };
      }),
    );
    for (k in expired.values()) {
      Map.remove(c, Text.compare, k);
    };
    expired.size();
  };
};
