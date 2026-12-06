# asm_calc

This is a training project that I made, so it could probably be written a lot better. I did not use AI.
It uses precedence climbing to parse the expression. I couldn't add the full git history, because I originally wrote this in a repo with my solutions to pwn.college challenges, and I don't want to publish those.

I think it's really fun to program in assembly, and it makes me appreciate what programming languages like C brings to the table.

## Assembling it

```
as -o calc.o calc.s # assemble
ld -o calc calc.o  # link
```

## Usage examples

### Addition
```
./calc 123+10 # addition
133
```

### Subtraction
```
./calc 1338-1
1337

/calc 1338--1 # Unary minus is also supported
1339
```

### Multiplication
```
./calc '10*10' # This needs to be in apostrophes
100

 ./calc 12\*12 # or * must be escaped due to shell expansion 
144

./calc 13x13 # I added x too for convenience
169
```

### Integer division
```
./calc 13/12 # It drops the remainder, I decided to not spend time implementing decimal division this time
1
```

### Exponential
```
./calc 2#4 # I used the hash character because ^ was already used for logical XOR
16

./calc 2#16
65536

~ ./calc 2#45 # this does not work for some reason. I'll get back to that
Segmentation fault

./calc 2#62
4611686018427387904

./calc 2#63 # It stops working here
-9223372036854775808
```

### Bitwise XOR
```
./calc 64^32
96

 ./calc 32^31
63

./calc 255^254
1
```

### Bitwise AND
```
./calc '31&15'
15

./calc '32&31'
0
```

### Bitwise NOT
```
./calc '~500' # this is pretty useless
-501
```

### Parentheses
```
./calc '5*(4+6)' 
50

./calc '5*(4+6)*2'
100
```

### A few others
```
./calc '10*2#8*2' # PEMDAS is followed
5120

./calc '5 * ( 4 + 6 ) * 2' # spaces are ignored
100

./calc 5 x 2 x 3 x 4 x 5 
600

./calc 5 x 2 x 3 x 4 x               5
600
```

