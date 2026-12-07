import Array "mo:core/Array";
import Iter "mo:core/Iter";
import Map "mo:core/Map";
import Queue "mo:core/Queue";
import Result "mo:core/Result";
import Set "mo:core/Set";
import Text "mo:core/Text";
import Types "./types";

module {
  public class IndexManager<T>(config : Types.TableConfig<T>, optState : ?Types.TableState<T>) {
    let (store, uniqueIndices, groupIndices) = switch (optState) {
      case (?st) { (st.store, st.uniqueIndices, st.groupIndices) };
      case (null) {
        (
          Map.empty<Text, T>(),
          Map.empty<Text, Map.Map<Text, Text>>(),
          Map.empty<Text, Map.Map<Text, Set.Set<Text>>>(),
        )
      };
    };

    // Initialize secondary index containers
    for (idx in config.indices.values()) {
      switch (idx.indexType) {
        case (#unique) {
          if (not Map.containsKey(uniqueIndices, Text.compare, idx.name)) {
            Map.add(uniqueIndices, Text.compare, idx.name, Map.empty<Text, Text>());
          };
        };
        case (#foreignKey or #index) {
          if (not Map.containsKey(groupIndices, Text.compare, idx.name)) {
            Map.add(groupIndices, Text.compare, idx.name, Map.empty<Text, Set.Set<Text>>());
          };
        };
      };
    };

    func addToGroup(subMap : Map.Map<Text, Set.Set<Text>>, key : Text, id : Text) : () {
      let bucket = switch (Map.get(subMap, Text.compare, key)) {
        case (?s) { s };
        case (null) { let s = Set.empty<Text>(); Map.add(subMap, Text.compare, key, s); s };
      };
      Set.add(bucket, Text.compare, id);
    };

    func removeFromGroup(subMap : Map.Map<Text, Set.Set<Text>>, key : Text, id : Text) : () {
      switch (Map.get(subMap, Text.compare, key)) {
        case (?bucket) {
          Set.remove(bucket, Text.compare, id);
          if (Set.isEmpty(bucket)) { Map.remove(subMap, Text.compare, key) };
        };
        case (null) {};
      };
    };

    public func insert(record : T) : Result.Result<T, Text> {
      let id = config.primaryKey(record);

      if (Map.containsKey(store, Text.compare, id)) {
        return #err("Primary key already exists: " # id);
      };

      // Check unique constraints before mutating state
      for (idx in config.indices.values()) {
        switch (idx.indexType) {
          case (#unique) {
            let key = idx.extractKey(record);
            switch (Map.get(uniqueIndices, Text.compare, idx.name)) {
              case (?subMap) {
                if (Map.containsKey(subMap, Text.compare, key)) {
                  return #err("Unique constraint violation on index '" # idx.name # "' for key: " # key);
                };
              };
              case (null) {};
            };
          };
          case (_) {};
        };
      };

      // Insert into primary store
      Map.add(store, Text.compare, id, record);

      // Index secondary keys
      for (idx in config.indices.values()) {
        let key = idx.extractKey(record);
        switch (idx.indexType) {
          case (#unique) {
            switch (Map.get(uniqueIndices, Text.compare, idx.name)) {
              case (?subMap) {
                Map.add(subMap, Text.compare, key, id);
              };
              case (null) {};
            };
          };
          case (#foreignKey or #index) {
            switch (Map.get(groupIndices, Text.compare, idx.name)) {
              case (?subMap) { addToGroup(subMap, key, id) };
              case (null) {};
            };
          };
        };
      };

      #ok(record);
    };

    public func insertMany(records : [T]) : Result.Result<[T], Text> {
      let insertedIds = Queue.empty<Text>();
      for (rec in records.values()) {
        switch (insert(rec)) {
          case (#ok(_)) {
            Queue.pushBack(insertedIds, config.primaryKey(rec));
          };
          case (#err(msg)) {
            // Roll back previously inserted records in this batch
            for (id in Queue.values(insertedIds)) {
              switch (get(id)) {
                case (?r) { ignore delete(r) };
                case (null) {};
              };
            };
            return #err("Batch insert aborted and rolled back: " # msg);
          };
        };
      };
      #ok(records);
    };

    public func exists(id : Text) : Bool {
      Map.containsKey(store, Text.compare, id);
    };

    public func get(id : Text) : ?T {
      Map.get(store, Text.compare, id);
    };

    public func getByUnique(indexName : Text, value : Text) : ?T {
      switch (Map.get(uniqueIndices, Text.compare, indexName)) {
        case (null) { null };
        case (?subMap) {
          switch (Map.get(subMap, Text.compare, value)) {
            case (null) { null };
            case (?id) { Map.get(store, Text.compare, id) };
          };
        };
      };
    };

    public func getByGroup(indexName : Text, value : Text) : [T] {
      switch (Map.get(groupIndices, Text.compare, indexName)) {
        case (null) { [] };
        case (?subMap) {
          switch (Map.get(subMap, Text.compare, value)) {
            case (null) { [] };
            case (?bucket) {
              Iter.toArray<T>(Iter.filterMap<Text, T>(Set.values(bucket), func(id : Text) : ?T {
                Map.get(store, Text.compare, id);
              }));
            };
          };
        };
      };
    };

    public func update(oldRecord : T, newRecord : T) : Result.Result<T, Text> {
      let id = config.primaryKey(oldRecord);
      let newId = config.primaryKey(newRecord);

      if (id != newId) {
        return #err("Primary key cannot be modified");
      };

      // Validate modified unique indices
      for (idx in config.indices.values()) {
        switch (idx.indexType) {
          case (#unique) {
            let oldKey = idx.extractKey(oldRecord);
            let newKey = idx.extractKey(newRecord);
            if (oldKey != newKey) {
              switch (Map.get(uniqueIndices, Text.compare, idx.name)) {
                case (?subMap) {
                  if (Map.containsKey(subMap, Text.compare, newKey)) {
                    return #err("Unique constraint violation on update for index '" # idx.name # "' for key: " # newKey);
                  };
                };
                case (null) {};
              };
            };
          };
          case (_) {};
        };
      };

      // Apply index updates
      for (idx in config.indices.values()) {
        let oldKey = idx.extractKey(oldRecord);
        let newKey = idx.extractKey(newRecord);
        if (oldKey != newKey) {
          switch (idx.indexType) {
            case (#unique) {
              switch (Map.get(uniqueIndices, Text.compare, idx.name)) {
                case (?subMap) {
                  Map.remove(subMap, Text.compare, oldKey);
                  Map.add(subMap, Text.compare, newKey, id);
                };
                case (null) {};
              };
            };
            case (#foreignKey or #index) {
              switch (Map.get(groupIndices, Text.compare, idx.name)) {
                case (?subMap) {
                  removeFromGroup(subMap, oldKey, id);
                  addToGroup(subMap, newKey, id);
                };
                case (null) {};
              };
            };
          };
        };
      };

      // Update primary store
      Map.add(store, Text.compare, id, newRecord);
      #ok(newRecord);
    };

    public func delete(record : T) : Result.Result<(), Text> {
      let id = config.primaryKey(record);

      if (not Map.containsKey(store, Text.compare, id)) {
        return #err("Record not found: " # id);
      };

      Map.remove(store, Text.compare, id);

      // Clean secondary indices
      for (idx in config.indices.values()) {
        let key = idx.extractKey(record);
        switch (idx.indexType) {
          case (#unique) {
            switch (Map.get(uniqueIndices, Text.compare, idx.name)) {
              case (?subMap) {
                Map.remove(subMap, Text.compare, key);
              };
              case (null) {};
            };
          };
          case (#foreignKey or #index) {
            switch (Map.get(groupIndices, Text.compare, idx.name)) {
              case (?subMap) { removeFromGroup(subMap, key, id) };
              case (null) {};
            };
          };
        };
      };

      #ok(());
    };

    public func all() : [T] {
      Iter.toArray<T>(Map.values(store));
    };

    public func clear() : () {
      Map.clear(store);
      for (m in Map.values(uniqueIndices)) { Map.clear(m) };
      for (m in Map.values(groupIndices)) { Map.clear(m) };
    };

    public func count() : Nat {
      Map.size(store);
    };

    public func getState() : Types.TableState<T> {
      {
        store = store;
        uniqueIndices = uniqueIndices;
        groupIndices = groupIndices;
      };
    };
  };
};
