import Map "mo:core/Map";
import Text "mo:core/Text";
import Time "mo:core/Time";

module {
  public type CacheEntry<V> = {
    value : V;
    lastAccessed : Int;
    expiresAt : ?Int;
  };

  type Node<V> = {
    key : Text;
    var value : V;
    var expiresAt : ?Int;
    var prev : ?Node<V>;
    var next : ?Node<V>;
  };

  public class LruCache<V>(capacityLimit : Nat) {
    private let map = Map.empty<Text, Node<V>>();
    private let capacity : Nat = if (capacityLimit == 0) 1 else capacityLimit;
    private var head : ?Node<V> = null;
    private var tail : ?Node<V> = null;

    public func size() : Nat {
      Map.size(map);
    };

    private func linkHead(node : Node<V>) : () {
      node.prev := null;
      node.next := head;
      switch (head) {
        case (?h) { h.prev := ?node };
        case (null) {};
      };
      head := ?node;
      switch (tail) {
        case (null) { tail := ?node };
        case (?_) {};
      };
    };

    private func unlink(node : Node<V>) : () {
      switch (node.prev) {
        case (?p) { p.next := node.next };
        case (null) { head := node.next };
      };
      switch (node.next) {
        case (?n) { n.prev := node.prev };
        case (null) { tail := node.prev };
      };
      node.prev := null;
      node.next := null;
    };

    private func moveToHead(node : Node<V>) : () {
      switch (head) {
        case (?h) {
          if (h.key == node.key) { return () };
        };
        case (null) {};
      };
      unlink(node);
      linkHead(node);
    };

    private func evictTail() : () {
      switch (tail) {
        case (null) {};
        case (?t) {
          unlink(t);
          Map.remove(map, Text.compare, t.key);
        };
      };
    };

    public func get(key : Text) : ?V {
      switch (Map.get(map, Text.compare, key)) {
        case (null) { null };
        case (?node) {
          switch (node.expiresAt) {
            case (?exp) {
              if (Time.now() >= exp) {
                unlink(node);
                Map.remove(map, Text.compare, key);
                return null;
              };
            };
            case (null) {};
          };
          moveToHead(node);
          ?node.value;
        };
      };
    };

    public func set(key : Text, value : V, ttlNanos : ?Int) : () {
      let now = Time.now();
      let expiresAt = switch (ttlNanos) {
        case (null) { null };
        case (?ttl) { ?(now + ttl) };
      };
      switch (Map.get(map, Text.compare, key)) {
        case (?node) {
          node.value := value;
          node.expiresAt := expiresAt;
          moveToHead(node);
        };
        case (null) {
          if (Map.size(map) >= capacity) {
            evictTail();
          };
          let node : Node<V> = {
            key;
            var value = value;
            var expiresAt = expiresAt;
            var prev = null;
            var next = null;
          };
          Map.add(map, Text.compare, key, node);
          linkHead(node);
        };
      };
    };

    public func delete(key : Text) : () {
      switch (Map.get(map, Text.compare, key)) {
        case (null) {};
        case (?node) {
          unlink(node);
          Map.remove(map, Text.compare, key);
        };
      };
    };

    public func clear() : () {
      Map.clear(map);
      head := null;
      tail := null;
    };
  };
};
