export interface DamageInput {
  attackPower: number;
  targetDefense: number;
  multiplier: number;
  critChance: number;
  pierceChance: number;
  rng?: () => number;
}

export interface DamageResult {
  damage: number;
  isCrit: boolean;
  isPierce: boolean;
}

export function resolveHitDamage(input: DamageInput): DamageResult {
  const rand = input.rng ?? Math.random;
  const isPierce = rand() < input.pierceChance;
  const isCrit = rand() < input.critChance;

  const effectiveDef = isPierce ? 0 : Math.max(0, input.targetDefense);
  const raw = Math.max(1, input.attackPower * input.multiplier - effectiveDef * 0.55);
  const finalDmg = Math.max(1, Math.round(raw * (isCrit ? 2.0 : 1.0)));

  return {
    damage: finalDmg,
    isCrit,
    isPierce,
  };
}
