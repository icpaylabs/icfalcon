module {
  public type Step = { version : Nat; run : () -> () };
  public func runAll(steps : [Step], from : Nat, to_ : Nat) : () {
    for (step in steps.values()) {
      if (step.version > from and step.version <= to_) { step.run() };
    };
  };
};
