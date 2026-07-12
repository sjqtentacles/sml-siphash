(* demo.sml - hash a couple of fixed strings under a fixed key, print hex.
   Deterministic: identical output on every run and both compilers. *)

structure H = Siphash

(* the canonical test key from the SipHash paper / reference vectors.h:
   https://github.com/veorq/SipHash/blob/master/vectors.h
   key bytes 00 01 02 .. 0f, read as two little-endian Word64 halves. *)
val key = { k0 = 0wx0706050403020100 : Word64.word
          , k1 = 0wx0f0e0d0c0b0a0908 : Word64.word
          }

val () = print "SipHash-2-4, key 000102030405060708090a0b0c0d0e0f:\n"
val () =
  List.app
    (fn s => print ("  hash(\"" ^ s ^ "\") = " ^ H.hashHex key s ^ "\n"))
    ["", "a", "hello", "sjqtentacles"]

val () = print "\nSame message, different keys (key sensitivity):\n"
val altKey = { k0 = 0wxdeadbeefcafebabe : Word64.word
             , k1 = 0wxfeedfacef0f0f0f0 : Word64.word
             }
val () = print ("  key A -> " ^ H.hashHex key "standard ml" ^ "\n")
val () = print ("  key B -> " ^ H.hashHex altKey "standard ml" ^ "\n")
