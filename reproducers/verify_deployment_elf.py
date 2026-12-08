import json,base64,hashlib,urllib.request
RPC="https://api.mainnet-beta.solana.com"
def rpc(method,params):
    req=urllib.request.Request(RPC,data=json.dumps({"jsonrpc":"2.0","id":1,"method":method,"params":params}).encode(),headers={"Content-Type":"application/json"})
    return json.load(urllib.request.urlopen(req,timeout=60))
pd="DMawCQzbgNTmbzaESc7o6pvL1KAeetY8zA7jNpzntHhU"
# header
h=rpc("getAccountInfo",[pd,{"encoding":"base64","dataSlice":{"offset":0,"length":45}}])
raw=base64.b64decode(h["result"]["value"]["data"][0])
import struct
tag=struct.unpack_from("<I",raw,0)[0]
slot=struct.unpack_from("<Q",raw,4)[0]
opt=raw[12]
auth=raw[13:45]
print("programdata tag(3=ProgramData):",tag)
print("deploy/upgrade slot:",slot)
print("has_authority:",opt)
# base58 encode authority
ALPH="123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
def b58(b):
    n=int.from_bytes(b,"big"); s=""
    while n>0: n,r=divmod(n,58); s=ALPH[r]+s
    pad=0
    for c in b:
        if c==0: pad+=1
        else: break
    return "1"*pad+s
print("upgrade_authority:",b58(auth))
# full account
full=rpc("getAccountInfo",[pd,{"encoding":"base64"}])
data=base64.b64decode(full["result"]["value"]["data"][0])
elf=data[45:]
# strip trailing zero padding for a 'tight' hash too
elf_tight=elf.rstrip(b"\x00")
print("programdata total bytes:",len(data))
print("elf region bytes (incl padding):",len(elf))
print("elf tight bytes:",len(elf_tight))
print("sha256(elf full region):",hashlib.sha256(elf).hexdigest())
print("sha256(elf tight):",hashlib.sha256(elf_tight).hexdigest())
open("deployed.so","wb").write(elf_tight)
# blocktime of slot
try:
    bt=rpc("getBlockTime",[slot])
    print("deploy slot blocktime:",bt.get("result"))
except Exception as e:
    print("blocktime err",e)
