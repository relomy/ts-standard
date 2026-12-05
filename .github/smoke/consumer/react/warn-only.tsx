import { useEffect } from "react";

export function Example({ name }: { name: string }) {
  useEffect(() => {
    document.title = name;
  }, []);
  return <div>{name}</div>;
}
