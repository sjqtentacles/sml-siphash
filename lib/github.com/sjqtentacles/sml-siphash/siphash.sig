(* siphash.sig

   SipHash-2-4, the add-rotate-xor pseudorandom function of Aumasson &
   Bernstein, "SipHash: a fast short-input PRF"
   (https://www.aumasson.jp/siphash/siphash.pdf). SipHash-2-4 uses 2
   compression rounds per message block and 4 finalization rounds.

   Pure and deterministic: no FFI, threads, clock, or randomness. The 128-bit
   key is supplied by the caller as two Word64.word halves (k0 = low 64 bits,
   k1 = high 64 bits, matching the reference C implementation's little-endian
   key layout), and the message is an SML `string` consumed byte-by-byte
   (each `Char.ord` truncated to a byte; callers passing arbitrary binary
   data should do so via a string of chars 0..255).

   All arithmetic in the implementation is done on `Word64.word` explicitly
   -- never the default `Word` type, whose width differs between MLton
   (32-bit) and Poly/ML (63-bit) and would silently produce different hash
   values per compiler. *)

signature SIPHASH =
sig
  (* hash {k0, k1} msg: SipHash-2-4 of `msg` under 128-bit key (k0, k1). *)
  val hash : {k0 : Word64.word, k1 : Word64.word} -> string -> Word64.word

  (* hash the message as a hex-encoded (lowercase, 16 hex digits) string,
     for convenience in demos/tests. *)
  val hashHex : {k0 : Word64.word, k1 : Word64.word} -> string -> string
end
