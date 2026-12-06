import { useEffect } from "react";

export const label = "Hello";

export function Example({ name }: { name: string }) {
  useEffect(() => {
    document.title = name;
  }, [name]);
  return <div>{name}</div>;
}
