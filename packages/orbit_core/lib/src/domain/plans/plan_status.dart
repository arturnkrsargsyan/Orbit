/// How a plan stands. A plan that didn't happen is kept, as honest
/// history; deleting is for mistakes (vault: D035).
enum PlanStatus { open, done, didntHappen }
