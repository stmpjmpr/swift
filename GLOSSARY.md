# PubNub Swift SDK

The native Swift client for PubNub. This glossary covers the language of Access Manager, the PubNub service that controls which clients may use which resources.

## Distribution

**Core SDK**:
The default PubNub library every client links. It has no concept of a Secret Key.
_Avoid_: main SDK, client SDK, base SDK

**Server SDK**:
The optional library, built on the Core SDK, that holds a Secret Key and offers Signing, Grant Token and Revoke Token. It runs on any supported platform.
_Avoid_: server module, server target, PAM module, admin SDK

## Access Manager

**Secret Key**:
The keyset credential that authorises administrative Access Manager operations and signs requests. Holding it means full control of the keyset.
_Avoid_: secret, admin key, server key

**Signature**:
A keyed hash of a request, made with the Secret Key and attached to it, that proves the sender holds the Secret Key.
_Avoid_: HMAC, request hash

**Signing**:
Attaching a Signature to an outgoing request.
_Avoid_: authenticating, sealing

**Token**:
A string issued by Access Manager that carries a set of permissions for named resources and resource patterns, presented by a client to use those resources.
_Avoid_: access token, PAM token, auth token

**Grant Token**:
The operation, requiring the Secret Key, that asks Access Manager to issue a Token.
_Avoid_: grant (alone), issue token, create token

**Authorized User ID**:
The one User ID a Token is bound to; only a client using that User ID may present the Token.
_Avoid_: authorized UUID, authorized user, owner

**Revoke Token**:
The operation, requiring the Secret Key, that invalidates a previously issued Token before it expires.
_Avoid_: delete token, cancel token

**Auth Key**:
A client-chosen string that legacy Access Manager attaches permissions to. Superseded by Token.
_Avoid_: auth token

**Grant**:
The legacy operation that attaches permissions to an Auth Key. Not to be confused with Grant Token.
_Avoid_: v2 grant (in prose, prefer "legacy Grant")
