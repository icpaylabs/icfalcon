module {
  public func runAll(steps : [() -> ()]) : () {
    for (step in steps.values()) { step() };
  };
};
