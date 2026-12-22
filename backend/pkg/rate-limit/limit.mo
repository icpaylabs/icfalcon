import Int "mo:core/Int";
import Map "mo:core/Map";
import Principal "mo:core/Principal";
import Time "mo:core/Time";

module {
  public type Bucket = { count : Nat; resetAt : Int };
  public type Store = Map.Map<Principal, Bucket>;
  public type CheckResult = {
    allowed : Bool;
    remaining : Nat;
    retryAfterSec : Nat;
  };

  public func empty() : Store { Map.empty() };

  public func check(store : Store, p : Principal, max : Nat, window : Int) : CheckResult {
    let now = Time.now();
    switch (Map.get(store, Principal.compare, p)) {
      case (?b) {
        if (now > b.resetAt) {
          Map.add(store, Principal.compare, p, { count = 1; resetAt = now + window });
          { allowed = true; remaining = if (max > 1) max - 1 else 0; retryAfterSec = 0 };
        } else if (b.count >= max) {
          let nsLeft = b.resetAt - now;
          let secLeft = if (nsLeft > 0) Int.abs((nsLeft + 999_999_999) / 1_000_000_000) else 1;
          { allowed = false; remaining = 0; retryAfterSec = secLeft };
        } else {
          let nextCount = b.count + 1;
          Map.add(store, Principal.compare, p, { count = nextCount; resetAt = b.resetAt });
          { allowed = true; remaining = if (max > nextCount) max - nextCount else 0; retryAfterSec = 0 };
        };
      };
      case (null) {
        Map.add(store, Principal.compare, p, { count = 1; resetAt = now + window });
        { allowed = true; remaining = if (max > 1) max - 1 else 0; retryAfterSec = 0 };
      };
    };
  };

  public func allow(store : Store, p : Principal, max : Nat, window : Int) : Bool {
    check(store, p, max, window).allowed;
  };
};
