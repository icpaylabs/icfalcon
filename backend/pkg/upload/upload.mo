import Iter "mo:core/Iter";
import Map "mo:core/Map";
import Nat "mo:core/Nat";

module {
  public type Part = { index : Nat; data : Blob };

  public type Upload = {
    id : Text;
    parts : Map.Map<Nat, Blob>;
    var totalBytes : Nat;
    var complete : Bool;
  };

  public func create(id : Text) : Upload {
    {
      id;
      parts = Map.empty<Nat, Blob>();
      var totalBytes = 0;
      var complete = false;
    };
  };

  // O(log N) out-of-order chunk insert; safely adjusts byte count on re-upload
  public func addPart(u : Upload, index : Nat, data : Blob) : () {
    switch (u.parts.get(Nat.compare, index)) {
      case (?prev) { u.totalBytes -= prev.size() };
      case (null) {};
    };
    u.parts.add(Nat.compare, index, data);
    u.totalBytes += data.size();
  };

  public func getPart(u : Upload, index : Nat) : ?Blob {
    u.parts.get(Nat.compare, index);
  };

  public func hasPart(u : Upload, index : Nat) : Bool {
    u.parts.containsKey(Nat.compare, index);
  };

  public func partCount(u : Upload) : Nat {
    u.parts.size();
  };

  public func listParts(u : Upload) : [Part] {
    Iter.toArray<Part>(
      Iter.map<(Nat, Blob), Part>(u.parts.entries(), func((index, data) : (Nat, Blob)) : Part {
        { index; data };
      }),
    );
  };

  public func markComplete(u : Upload) : () {
    u.complete := true;
  };
};
