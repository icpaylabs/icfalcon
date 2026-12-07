import Array "mo:core/Array";
import Map "mo:core/Map";
import Order "mo:core/Order";
import Queue "mo:core/Queue";
import Set "mo:core/Set";
import Text "mo:core/Text";
import Types "./types";

module {
  public class Query<T>(records : [T]) {
    public func where(predicate : T -> Bool) : Query<T> {
      let filtered = records.filter(predicate);
      Query<T>(filtered);
    };

    // O(N log N) sort using mo:core/Array.sort and Order.Order
    public func orderByCmp(cmp : (T, T) -> Order.Order) : Query<T> {
      let sorted = records.sort(cmp);
      Query<T>(sorted);
    };

    // Backwards-compatible boolean comparator sort backed by O(N log N) Array.sort
    public func orderBy(isLessThanOrEqual : (T, T) -> Bool) : Query<T> {
      let sorted = records.sort(func(a : T, b : T) : Order.Order {
        let ab = isLessThanOrEqual(a, b);
        let ba = isLessThanOrEqual(b, a);
        if (ab and ba) { #equal }
        else if (ab) { #less }
        else { #greater };
      });
      Query<T>(sorted);
    };

    public func skip(count : Nat) : Query<T> {
      let total = records.size();
      let start = if (count > total) { total } else { count };
      Query<T>(records.sliceToArray(start, total));
    };

    public func take(count : Nat) : Query<T> {
      let total = records.size();
      let len = if (count > total) { total } else { count };
      Query<T>(records.sliceToArray(0, len));
    };

    public func paginate(offset : Nat, limit : Nat) : Types.Page<T> {
      let total = records.size();
      let start = if (offset > total) { total } else { offset };
      let end = if (start + limit > total) { total } else { start + limit };
      let slice = records.sliceToArray(start, end);
      {
        items = slice;
        total = total;
        offset = offset;
        limit = limit;
        hasMore = end < total;
      };
    };

    public func first() : ?T {
      if (records.size() == 0) { null } else { ?records[0] };
    };

    public func last() : ?T {
      let n = records.size();
      if (n == 0) { null } else { ?records[n - 1] };
    };

    public func exists() : Bool {
      records.size() > 0;
    };

    public func isEmpty() : Bool {
      records.size() == 0;
    };

    public func any(predicate : T -> Bool) : Bool {
      records.any(predicate);
    };

    public func allMatch(predicate : T -> Bool) : Bool {
      records.all(predicate);
    };

    public func map<U>(fn : T -> U) : [U] {
      records.map(fn);
    };

    public func pluck<U>(fn : T -> U) : [U] {
      records.map(fn);
    };

    public func sum(fn : T -> Nat) : Nat {
      var total : Nat = 0;
      for (r in records.values()) {
        total += fn(r);
      };
      total;
    };

    public func minBy(cmp : (T, T) -> Order.Order) : ?T {
      if (records.size() == 0) { return null };
      var best = records[0];
      for (r in records.values()) {
        if (cmp(r, best) == #less) {
          best := r;
        };
      };
      ?best;
    };

    public func maxBy(cmp : (T, T) -> Order.Order) : ?T {
      if (records.size() == 0) { return null };
      var best = records[0];
      for (r in records.values()) {
        if (cmp(r, best) == #greater) {
          best := r;
        };
      };
      ?best;
    };

    public func groupBy(keyFn : T -> Text) : Map.Map<Text, [T]> {
      let buckets = Map.empty<Text, Queue.Queue<T>>();
      for (r in records.values()) {
        let k = keyFn(r);
        switch (buckets.get(Text.compare, k)) {
          case (?q) { Queue.pushBack(q, r) };
          case (null) {
            let q = Queue.empty<T>();
            Queue.pushBack(q, r);
            buckets.add(Text.compare, k, q);
          };
        };
      };
      let groups = Map.empty<Text, [T]>();
      for ((k, q) in buckets.entries()) {
        groups.add(Text.compare, k, Queue.toArray(q));
      };
      groups;
    };

    public func distinctBy(keyFn : T -> Text) : Query<T> {
      let seen = Set.empty<Text>();
      let unique = records.filter(func(r : T) : Bool {
        let k = keyFn(r);
        if (seen.contains(Text.compare, k)) {
          false;
        } else {
          seen.add(Text.compare, k);
          true;
        };
      });
      Query<T>(unique);
    };

    public func count() : Nat {
      records.size();
    };

    public func toArray() : [T] {
      records;
    };
  };
};
