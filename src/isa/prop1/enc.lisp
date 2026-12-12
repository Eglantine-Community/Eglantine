;;;; enc.lisp - the Propeller 1's instructions: their encodings, flags and clocks
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The facts of each row are checked against the "Propeller Assembly Instruction Master Table" of the
;;;; Propeller Manual v1.2 [P1MAN] pp.254 and 255, a reference only: the build reads no copy of it, and
;;;; no copy is kept (the maintainer's choice). The encodings also agree with [FLEXSPIN]'s base words.
;;;;
;;;; (defprop1-op NAME PATTERN :syntax :z :c :written :clocks :note): a decode row and the manual's columns;
;;;; (defprop1-alias NAME OP :syntax :r :i): a row of the table that is OP with other defaults.

(in-package :isa.prop1)

(defprop1-op abs "101010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op absneg "101011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op add "100000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+S=0" :c "Unsigned Carry" :written t :clocks "4")
(defprop1-op addabs "100010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D + |S| = 0" :c "Unsigned Carry" :written t :clocks "4" :note 3)
(defprop1-op adds "110100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op addsx "110110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Z & (D+S+C = 0)" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op addx "110010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Z & (D+S+C = 0)" :c "Unsigned Carry" :written t :clocks "4")
(defprop1-op and "011000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-alias test and :syntax "D, S" :r 0 :i nil)
(defprop1-op andn "011001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-alias testn andn :syntax "D, S" :r 0 :i nil)
(defprop1-op jmpret "010111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "4")
(defprop1-alias call jmpret :syntax "#S" :r 1 :i 1)
(defprop1-alias jmp jmpret :syntax "S" :r 0 :i nil)
(defprop1-alias ret jmpret :syntax "" :r 0 :i 1)
(defprop1-op clkset "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 000"
  :syntax "D" :z "---" :c "---" :written nil :clocks "8..23" :note 1)
(defprop1-op sub "100001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D-S=0" :c "Unsigned Borrow" :written t :clocks "4")
(defprop1-alias cmp sub :syntax "D, S" :r 0 :i nil)
(defprop1-op cmps "110000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D=S" :c "Signed (D < S)" :written nil :clocks "4")
(defprop1-op cmpsub "111000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D=S" :c "Unsigned (D => S)" :written t :clocks "4")
(defprop1-op cmpsx "110001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Z & (D = S+C)" :c "Signed (D < S+C)" :written nil :clocks "4")
(defprop1-op subx "110011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Z & (D-(S+C) = 0)" :c "Unsigned Borrow" :written t :clocks "4")
(defprop1-alias cmpx subx :syntax "D, S" :r 0 :i nil)
(defprop1-op cogid "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 001"
  :syntax "D" :z "ID = 0" :c "0" :written t :clocks "8..23" :note 1)
(defprop1-op coginit "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 010"
  :syntax "D" :z "ID = 0" :c "No Cog Free" :written nil :clocks "8..23" :note 1)
(defprop1-op cogstop "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 011"
  :syntax "D" :z "Stopped ID = 0" :c "No Cog Free" :written nil :clocks "8..23" :note 1)
(defprop1-op djnz "111001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Unsigned Borrow" :written t :clocks "4 or 8" :note 2)
(defprop1-op hubop "000011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written nil :clocks "8..23" :note 1)
(defprop1-op lockclr "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 111"
  :syntax "D" :z "ID = 0" :c "Prior Lock State" :written nil :clocks "8..23" :note 1)
(defprop1-op locknew "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 100"
  :syntax "D" :z "ID = 0" :c "No Lock Free" :written t :clocks "8..23" :note 1)
(defprop1-op lockret "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 101"
  :syntax "D" :z "ID = 0" :c "No Lock Free" :written nil :clocks "8..23" :note 1)
(defprop1-op lockset "000011 z:1 c:1 r:1 1 con:4 d:9 ------ 110"
  :syntax "D" :z "ID = 0" :c "Prior Lock State" :written nil :clocks "8..23" :note 1)
(defprop1-op max "010011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "S=0" :c "Unsigned (D < S)" :written t :clocks "4")
(defprop1-op maxs "010001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "S=0" :c "Signed (D < S)" :written t :clocks "4")
(defprop1-op min "010010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "S=0" :c "Unsigned (D < S)" :written t :clocks "4")
(defprop1-op mins "010000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "S=0" :c "Signed (D < S)" :written t :clocks "4")
(defprop1-op mov "101000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op movd "010101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "4")
(defprop1-op movi "010110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "4")
(defprop1-op movs "010100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "4")
(defprop1-op muxc "011100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-op muxnc "011101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-op muxnz "011111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-op muxz "011110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-op neg "101001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op negc "101100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op negnc "101101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op negnz "101111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op negz "101110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "S[31]" :written t :clocks "4")
(defprop1-op nop "------ ---- 0000 --------- ---------"
  :syntax "" :z "---" :c "---" :written nil :clocks "4")
(defprop1-op or "011010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
(defprop1-op rcl "001101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[31]" :written t :clocks "4")
(defprop1-op rcr "001100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[0]" :written t :clocks "4")
(defprop1-op rdbyte "000000 z:1 c:1 1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "8..23" :note 1)
(defprop1-op rdlong "000010 z:1 c:1 1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "8..23" :note 1)
(defprop1-op rdword "000001 z:1 c:1 1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written t :clocks "8..23" :note 1)
(defprop1-op rev "001111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[0]" :written t :clocks "4")
(defprop1-op rol "001001 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[31]" :written t :clocks "4")
(defprop1-op ror "001000 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[0]" :written t :clocks "4")
(defprop1-op sar "001110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[0]" :written t :clocks "4")
(defprop1-op shl "001011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[31]" :written t :clocks "4")
(defprop1-op shr "001010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "D[0]" :written t :clocks "4")
(defprop1-op subabs "100011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D - |S| = 0" :c "Unsigned Borrow" :written t :clocks "4" :note 4)
(defprop1-op subs "110101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D-S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op subsx "110111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Z & (D-(S+C) = 0)" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op sumc "100100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+/-S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op sumnc "100101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+/-S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op sumnz "100111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+/-S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op sumz "100110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D+/-S=0" :c "Signed Overflow" :written t :clocks "4")
(defprop1-op tjnz "111010 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D=0" :c "0" :written nil :clocks "4 or 8" :note 2)
(defprop1-op tjz "111011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "D=0" :c "0" :written nil :clocks "4 or 8" :note 2)
(defprop1-op waitcnt "111110 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Unsigned Carry" :written t :clocks "6+")
(defprop1-op waitpeq "111100 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written nil :clocks "6+")
(defprop1-op waitpne "111101 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written nil :clocks "6+")
(defprop1-op waitvid "111111 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "---" :written nil :clocks "4+" :note 5)
(defprop1-op wrbyte "000000 z:1 c:1 0 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "---" :c "---" :written nil :clocks "8..23" :note 1)
(defprop1-op wrlong "000010 z:1 c:1 0 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "---" :c "---" :written nil :clocks "8..23" :note 1)
(defprop1-op wrword "000001 z:1 c:1 0 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "---" :c "---" :written nil :clocks "8..23" :note 1)
(defprop1-op xor "011011 z:1 c:1 r:1 i:1 con:4 d:9 s:9"
  :syntax "D, S" :z "Result = 0" :c "Parity of Result" :written t :clocks "4")
