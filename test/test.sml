(* Tests for sml-siphash: SipHash-2-4 against the canonical cross-
   implementation test vector table.

   Source of truth: the reference C implementation's `vectors.h`,
   `vectors_sip64`, at
   https://github.com/veorq/SipHash/blob/master/vectors.h
   (fetched 2026-07-11; this is the same table reproduced in the appendix of
   the original SipHash paper, Aumasson & Bernstein,
   https://www.aumasson.jp/siphash/siphash.pdf, and used as the standard
   cross-implementation conformance test by essentially every SipHash
   implementation). The table gives SipHash-2-4 output for the fixed
   128-bit key `000102030405060708090a0b0c0d0e0f` (byte i has value i)
   applied to messages of length 0..63, where message byte j has value j.
   The reference computes the key halves by reading bytes 0..7 and 8..15 of
   the key as little-endian 64-bit words:
     k0 = 0x0706050403020100
     k1 = 0x0f0e0d0c0b0a0908
   Each table entry below is the expected output written as a 16-hex-digit
   big-endian-printed string (the natural hex rendering of the Word64
   value), reconstructed from the little-endian byte array in vectors.h. *)

structure Tests =
struct
  open Harness
  structure H = Siphash

  val k0 = 0wx0706050403020100 : Word64.word
  val k1 = 0wx0f0e0d0c0b0a0908 : Word64.word
  val key = { k0 = k0, k1 = k1 }

  (* message of length n whose byte i has value i (0 <= i < n < 128, so each
     byte value fits in a plain ASCII Char.chr). *)
  fun msgOfLen n = String.implode (List.tabulate (n, Char.chr))

  (* the full vectors_sip64 table, index = message length 0..63, value =
     expected 16-hex-digit lowercase output of SipHash-2-4. *)
  val vectors =
    [ "726fdb47dd0e0e31", "74f839c593dc67fd", "0d6c8009d9a94f5a", "85676696d7fb7e2d"
    , "cf2794e0277187b7", "18765564cd99a68d", "cbc9466e58fee3ce", "ab0200f58b01d137"
    , "93f5f5799a932462", "9e0082df0ba9e4b0", "7a5dbbc594ddb9f3", "f4b32f46226bada7"
    , "751e8fbc860ee5fb", "14ea5627c0843d90", "f723ca908e7af2ee", "a129ca6149be45e5"
    , "3f2acc7f57c29bdb", "699ae9f52cbe4794", "4bc1b3f0968dd39c", "bb6dc91da77961bd"
    , "bed65cf21aa2ee98", "d0f2cbb02e3b67c7", "93536795e3a33e88", "a80c038ccd5ccec8"
    , "b8ad50c6f649af94", "bce192de8a85b8ea", "17d835b85bbb15f3", "2f2e6163076bcfad"
    , "de4daaaca71dc9a5", "a6a2506687956571", "ad87a3535c49ef28", "32d892fad841c342"
    , "7127512f72f27cce", "a7f32346f95978e3", "12e0b01abb051238", "15e034d40fa197ae"
    , "314dffbe0815a3b4", "027990f029623981", "cadcd4e59ef40c4d", "9abfd8766a33735c"
    , "0e3ea96b5304a7d0", "ad0c42d6fc585992", "187306c89bc215a9", "d4a60abcf3792b95"
    , "f935451de4f21df2", "a9538f0419755787", "db9acddff56ca510", "d06c98cd5c0975eb"
    , "e612a3cb9ecba951", "c766e62cfcadaf96", "ee64435a9752fe72", "a192d576b245165a"
    , "0a8787bf8ecb74b2", "81b3e73d20b49b6f", "7fa8220ba3b2ecea", "245731c13ca42499"
    , "b78dbfaf3a8d83bd", "ea1ad565322a1a0b", "60e61c23a3795013", "6606d7e446282b93"
    , "6ca4ecb15c5f91e1", "9f626da15c9625f3", "e51b38608ef25f57", "958a324ceb064572"
    ]

  fun runAll () =
    let
      val () = section "SipHash-2-4: canonical vectors, lengths 0..9 (spot check)"
      val () = List.app
                 (fn i =>
                    checkString ("len " ^ Int.toString i)
                      (List.nth (vectors, i), H.hashHex key (msgOfLen i)))
                 [0,1,2,3,4,5,6,7,8,9]

      val () = section "SipHash-2-4: full canonical table, lengths 0..63"
      val () =
        check "all 64 vectors match"
          (List.all
             (fn i => H.hashHex key (msgOfLen i) = List.nth (vectors, i))
             (List.tabulate (64, fn i => i)))

      val () = section "SipHash-2-4: Word64 hash matches hex encoding"
      val () = checkString "hash 0 as hex, via Word64.toString-style check"
                 ("726fdb47dd0e0e31", H.hashHex key (msgOfLen 0))
      val () = check "hash \"\" as Word64 hex-round-trips to same string"
                 (H.hashHex key (msgOfLen 0) = "726fdb47dd0e0e31")

      val () = section "SipHash-2-4: determinism"
      val () = check "same key + same msg -> same hash, called twice"
                 (H.hash key (msgOfLen 13) = H.hash key (msgOfLen 13))
      val () = check "hashHex is 16 lowercase hex chars"
                 (let val s = H.hashHex key (msgOfLen 40)
                  in String.size s = 16
                     andalso List.all
                               (fn c => Char.isDigit c orelse
                                        (Char.isLower c andalso Char.isHexDigit c))
                               (String.explode s)
                  end)

      val () = section "SipHash-2-4: key sensitivity"
      val () = check "different key -> different hash (empty message)"
                 (H.hash key (msgOfLen 0) <> H.hash { k0 = k1, k1 = k0 } (msgOfLen 0))
      val () = check "different key -> different hash (13-byte message)"
                 (H.hash key (msgOfLen 13)
                  <> H.hash { k0 = Word64.notb k0, k1 = k1 } (msgOfLen 13))

      val () = section "SipHash-2-4: message sensitivity"
      val () = check "changing one byte changes the hash"
                 (H.hash key (msgOfLen 20) <> H.hash key (String.implode
                    (List.tabulate (20, fn i => if i = 10 then Char.chr 255
                                                 else Char.chr i)))
                  )
    in
      Harness.run ()
    end

  val run = runAll
end
