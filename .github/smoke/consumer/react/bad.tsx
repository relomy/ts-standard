import { useEffect } from "react";

export function helper() {}

export function Example({ name }: { name: string }) {
  if (name) {
    useEffect(() => {
      document.title = name;
    }, []);
  }
  return <div>{name}</div>;
}
