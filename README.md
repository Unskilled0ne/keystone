> **Moved.** This guard is now `keystone` in [appsec-gates](https://github.com/Unskilled0ne/appsec-gates), alongside the other application-security guards and an AST scanner. This repository is archived.

# keystone

**JWTs signed with a high-entropy secret — a guessable HS256 secret proven forgeable both ways in CI.**

An HS256 JWT is only as strong as its signing secret. The signature is an HMAC
anyone can test **offline**: given one real token, an attacker runs a wordlist
against it, and the moment a candidate verifies they hold the secret — and can
mint any token, including `role: admin`. `keystone` performs that crack, forges
an admin token the server accepts, then shows a long random secret defeating the
same attack — on every push.

```
mint({role:user}, secret="password")          ─► token
crack_hs256(token, wordlist)                    ─► "password"                 → CRACKED (the risk)
mint({role:admin}, "password") → server decode  ─► accepted as admin           → FORGED
crack_hs256(token signed with token_hex(32), …) ─► None                        → RESISTS
```

## How it works

[`keystone.py`](keystone.py):

- **`crack_hs256(token, wordlist)`** — the attack. For each candidate it calls
  `jwt.decode(token, candidate, algorithms=["HS256"])`; a verifying candidate is
  the secret. Because verification is local, the attacker needs only one token
  and no interaction with the server.
- **`mint(claims, secret)`** — issues an HS256 token (used both by the server and,
  once the secret leaks, by the attacker to forge).

The fix is not code, it's the **secret**: generate it with
`secrets.token_hex(32)` or longer — never a word, product name or reused
password. The test proves such a secret is not recovered by the wordlist.

## Run it

Requires Docker.

```bash
bash tests/run_secret.sh
```

Expected tail:

```
 keystone jwt secret strength: 4 passed, 0 failed
```

## Layout

```
keystone.py            mint + crack_hs256 (the offline attack)
tests/test_keystone.py the two-way proof (weak secret cracked + admin forged; strong secret resists)
tests/run_secret.sh    runs it in a pinned Python image
.github/workflows/     CI: the secret-strength proof + shellcheck
```

## Limits (what this does and does not prove)

- **A short wordlist stands in for a real cracking run.** Dedicated tools
  (hashcat's JWT mode, `jwt_tool`) test billions of candidates; the CI uses a
  tiny list to prove the mechanism. The defence — high entropy — is what makes
  the real run infeasible, not a small keyspace.
- **Prefer asymmetric signing for multi-party tokens.** With RS256/ES256 the
  verifier holds only the *public* key, so a leaked verification key can't mint
  tokens at all (see the companion `pinion` repo for verify-and-pin).
- **Rotate and store the secret properly.** Keep it out of source and config
  that ships; load it from a secret manager, and rotate it (with an overlap
  window) so a suspected leak is recoverable.
- **`crack_hs256` is a teaching device** — pointed only at tokens whose secret
  you are entitled to test.

## License

MIT — see [LICENSE](LICENSE).
