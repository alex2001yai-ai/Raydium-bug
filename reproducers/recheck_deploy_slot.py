import json,base64,hashlib,urllib.request,struct,datetime
RPC="https://api.mainnet-beta.solana.com"
def rpc(m,p):
    r=urllib.request.Request(RPC,data=json.dumps({"jsonrpc":"2.0","id":1,"method":m,"params":p}).encode(),headers={"Content-Type":"application/json"})
    return json.load(urllib.request.urlopen(r,timeout=90))
pd="DMawCQzbgNTmbzaESc7o6pvL1KAeetY8zA7jNpzntHhU"
h=rpc("getAccountInfo",[pd,{"encoding":"base64","dataSlice":{"offset":0,"length":13}}])
raw=base64.b64decode(h["result"]["value"]["data"][0])
slot=struct.unpack_from("<Q",raw,4)[0]
print("ProgramData.slot (canonical last-deploy slot):",slot)
for s in [slot]:
    try:
        bt=rpc("getBlockTime",[s]).get("result")
        print("  getBlockTime:",bt, datetime.datetime.utcfromtimestamp(bt).isoformat() if bt else None)
    except Exception as e: print("  bt err",e)
# full hash recompute
full=rpc("getAccountInfo",[pd,{"encoding":"base64"}])
data=base64.b64decode(full["result"]["value"]["data"][0])
elf=data[45:].rstrip(b"\x00")
print("tight ELF sha256:",hashlib.sha256(elf).hexdigest())
print("matches earlier 7e691824...:", hashlib.sha256(elf).hexdigest().startswith("7e691824"))
