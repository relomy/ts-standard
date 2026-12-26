// The smoke consumer does not install React. Without types, every React import
// is `error`-typed and fails the no-unsafe rules.
declare module "react" {
  export function useEffect(effect: () => void, deps?: unknown[]): void;
}

declare namespace JSX {
  interface Element {
    readonly tag: string;
  }
  interface IntrinsicElements {
    div: object;
  }
}
