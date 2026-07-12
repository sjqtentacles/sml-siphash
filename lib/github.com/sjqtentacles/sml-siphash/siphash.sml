(* siphash.sml - SipHash-2-4 (Aumasson & Bernstein).

   All state (v0..v3) and arithmetic is `Word64.word` explicitly throughout:
   never the bare `Word` type, whose width is compiler-dependent (32-bit
   under MLton, 63-bit under Poly/ML) and would silently diverge between the
   two compilers. Word64 is a fixed 64-bit type on both. *)

structure Siphash :> SIPHASH =
struct
  infix >> << xorb andb orb
  val op >> = Word64.>>
  val op << = Word64.<<
  val op xorb = Word64.xorb
  val op andb = Word64.andb
  val op orb = Word64.orb
  val ++ = Word64.+
  infix ++

  fun rotl (x : Word64.word, r : Word.word) : Word64.word =
    (x << r) orb (x >> (0w64 - r))

  (* one SipRound, per the reference: mixes (v0,v1,v2,v3) in place. *)
  fun sipRound (v0, v1, v2, v3) =
    let
      val v0 = v0 ++ v1
      val v1 = rotl (v1, 0w13)
      val v1 = v1 xorb v0
      val v0 = rotl (v0, 0w32)
      val v2 = v2 ++ v3
      val v3 = rotl (v3, 0w16)
      val v3 = v3 xorb v2
      val v0 = v0 ++ v3
      val v3 = rotl (v3, 0w21)
      val v3 = v3 xorb v0
      val v2 = v2 ++ v1
      val v1 = rotl (v1, 0w17)
      val v1 = v1 xorb v2
      val v2 = rotl (v2, 0w32)
    in (v0, v1, v2, v3) end

  fun times n f x = if n <= 0 then x else times (n - 1) f (f x)

  (* read byte i of the message string as a Word64 (0..255). *)
  fun byteAt (s, i) = Word64.fromInt (Char.ord (String.sub (s, i)))

  (* little-endian 64-bit word from bytes s[off..off+7], with `avail` bytes
     available (avail <= 8; used for the final short/partial block, which
     also encodes the total message length in its top byte per the spec). *)
  fun le64 (s, off, avail) =
    let
      fun go (j, acc) =
        if j >= avail then acc
        else go (j + 1, acc orb ((byteAt (s, off + j)) << (Word.fromInt (8 * j))))
    in go (0, 0w0) end

  fun hash { k0 : Word64.word, k1 : Word64.word } (msg : string) : Word64.word =
    let
      val v0 = k0 xorb 0wx736f6d6570736575
      val v1 = k1 xorb 0wx646f72616e646f6d
      val v2 = k0 xorb 0wx6c7967656e657261
      val v3 = k1 xorb 0wx7465646279746573

      val len = String.size msg
      val nBlocks = len div 8  (* number of full 8-byte blocks *)

      fun compress ((v0, v1, v2, v3), m) =
        let
          val v3 = v3 xorb m
          val (v0, v1, v2, v3) = times 2 sipRound (v0, v1, v2, v3)
          val v0 = v0 xorb m
        in (v0, v1, v2, v3) end

      fun loop (i, state) =
        if i >= nBlocks then state
        else
          let val m = le64 (msg, i * 8, 8)
          in loop (i + 1, compress (state, m)) end

      val state = loop (0, (v0, v1, v2, v3))

      (* final partial block: remaining bytes, little-endian, with the
         message length modulo 256 in the top byte. *)
      val remOff = nBlocks * 8
      val remLen = len - remOff
      val lastBlock =
        (le64 (msg, remOff, remLen))
        orb ((Word64.fromInt (len mod 256)) << 0w56)

      val (v0, v1, v2, v3) = compress (state, lastBlock)

      (* finalization: xor v2 with 0xff, then 4 more SipRounds. *)
      val v2 = v2 xorb 0wxff
      val (v0, v1, v2, v3) = times 4 sipRound (v0, v1, v2, v3)
    in
      v0 xorb v1 xorb v2 xorb v3
    end

  val hexDigits = "0123456789abcdef"

  fun hashHex key msg =
    let
      val h = hash key msg
      fun nibble i =
        String.sub (hexDigits,
          Word64.toInt (Word64.andb (Word64.>> (h, Word.fromInt (4 * (15 - i))), 0wxf)))
    in String.implode (List.tabulate (16, nibble)) end
end
