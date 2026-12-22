import Blob "mo:core/Blob";
import Nat "mo:core/Nat";
import Text "mo:core/Text";

module {
  public let MAX_INGRESS_BYTES : Nat = 1_048_576;
  public let MAX_REPLY_BYTES : Nat = 2_097_152;
  public let MAX_PAGE_LIMIT : Nat = 100;

  public type Method = { #get; #post; #head };
  public type Header = { name : Text; value : Text };
  public type Request = {
    url : Text;
    method : Method;
    headers : [Header];
    body : [Nat8];
    maxResponseBytes : ?Nat64;
  };

  public type HttpRequest = {
    method : Text;
    url : Text;
    headers : [(Text, Text)];
    body : Blob;
    certificate_version : ?Nat16;
  };

  public type HttpResponse = {
    status_code : Nat16;
    headers : [(Text, Text)];
    body : Blob;
    upgrade : ?Bool;
  };

  public func clampLimit(limit : Nat) : Nat {
    if (limit == 0) 20 else if (limit > MAX_PAGE_LIMIT) MAX_PAGE_LIMIT else limit;
  };

  public func get(url : Text) : Request {
    { url; method = #get; headers = []; body = []; maxResponseBytes = ?2_000_000 };
  };

  public func post(url : Text, body : [Nat8]) : Request {
    { url; method = #post; headers = []; body; maxResponseBytes = ?2_000_000 };
  };

  public func errorResponse(status_code : Nat16, message : Text) : HttpResponse {
    let payload = "{\"error\":\"" # message # "\"}";
    {
      status_code;
      headers = [("Content-Type", "application/json"), ("Cache-Control", "no-store")];
      body = Text.encodeUtf8(payload);
      upgrade = null;
    };
  };

  public func tooManyRequestsResponse(retryAfterSec : Nat) : HttpResponse {
    let payload = "{\"error\":\"Too many requests\",\"retryAfterSec\":" # Nat.toText(retryAfterSec) # "}";
    {
      status_code = 429;
      headers = [
        ("Content-Type", "application/json"),
        ("Retry-After", Nat.toText(retryAfterSec)),
        ("Cache-Control", "no-store"),
      ];
      body = Text.encodeUtf8(payload);
      upgrade = null;
    };
  };
};
