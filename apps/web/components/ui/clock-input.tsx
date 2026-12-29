import type { InputHTMLAttributes } from "react";
import { maskClockInput } from "@/lib/duration";

type Props = Omit<InputHTMLAttributes<HTMLInputElement>, "onChange" | "type" | "inputMode"> & {
  onValueChange: (value: string) => void;
};

/** Time entry: numeric keypad, digits fill the clock from the right (3222 -> 32:22). */
export function ClockInput({ onValueChange, ...props }: Props) {
  return (
    <input
      autoComplete="off"
      {...props}
      type="text"
      inputMode="numeric"
      onChange={(e) => onValueChange(maskClockInput(e.target.value))}
    />
  );
}
