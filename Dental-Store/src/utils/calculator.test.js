import { describe, it, expect } from 'vitest';
import { add } from './calculator';

describe('Calculator Tests', () => {
  it('should add two numbers', () => {
    expect(add(2, 3)).toBe(5);
  });
});