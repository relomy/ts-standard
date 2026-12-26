declare const loose: ReturnType<typeof JSON.parse>;
declare function take(value: string): void;

export const argument = () => take(loose);
export const assignment = () => {
  const value: string = loose;
  return value;
};
export const call = () => {
  loose();
};
export const member = () => {
  void loose.name;
};
export const returned = (): string => loose;
