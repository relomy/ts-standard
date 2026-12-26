// The allowance is for node:test only: the same names from elsewhere still fail.
declare function test(): Promise<void>;
declare function it(): Promise<void>;
declare function describe(): Promise<void>;
declare function suite(): Promise<void>;
declare function skip(): Promise<void>;
declare function todo(): Promise<void>;
declare function only(): Promise<void>;

export function run() {
  test();
  it();
  describe();
  suite();
  skip();
  todo();
  only();
}
