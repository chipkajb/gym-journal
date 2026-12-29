/** @jest-environment jsdom */
import { fireEvent, render, screen } from "@testing-library/react";
import { ClockInput } from "@/components/ui/clock-input";

it("opens the numeric keypad and inserts the colon", () => {
  const onValueChange = jest.fn();
  render(<ClockInput aria-label="time" value="" onValueChange={onValueChange} />);
  const input = screen.getByLabelText("time");

  expect(input.getAttribute("inputmode")).toBe("numeric");
  fireEvent.change(input, { target: { value: "3222" } });
  expect(onValueChange).toHaveBeenCalledWith("32:22");
});
