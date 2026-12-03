-- DIFinearts: digital signing + final Artist Agreement and Artist NDA
-- Run this once in Supabase: SQL Editor > New query > paste everything > Run.
-- Safe to run twice: the signing setup uses "if not exists" / "or replace", and the
-- documents are added as new versions (older versions are kept, just hidden).

-- ---------------------------------------------------------------------------
-- 1. Electronic signature records
-- ---------------------------------------------------------------------------
create table if not exists public.document_signatures (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  document_id uuid not null references public.legal_documents(id),
  signed_name text not null check (length(trim(signed_name)) > 1),
  document_hash text,
  user_agent text,
  signed_at timestamptz not null default now(),
  unique (user_id, document_id)
);

alter table public.document_signatures enable row level security;
grant select, insert on public.document_signatures to authenticated;

drop policy if exists "signatures: read own or admin" on public.document_signatures;
create policy "signatures: read own or admin" on public.document_signatures
  for select using (user_id = auth.uid() or public.is_admin());

drop policy if exists "signatures: insert own" on public.document_signatures;
create policy "signatures: insert own" on public.document_signatures
  for insert with check (user_id = auth.uid());
-- No update or delete policies: a signature record cannot be changed or removed from the website.

-- The server (not the browser) stamps the time and the SHA-256 fingerprint of the exact text signed.
create or replace function public.stamp_signature() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.signed_name := trim(new.signed_name);
  new.signed_at := now();
  select encode(sha256(convert_to(body, 'UTF8')), 'hex')
    into new.document_hash
    from public.legal_documents where id = new.document_id;
  return new;
end $$;

drop trigger if exists stamp_signature on public.document_signatures;
create trigger stamp_signature before insert on public.document_signatures
  for each row execute function public.stamp_signature();

-- At sign-up the typed names travel with the account; this records them.
-- It never blocks sign-up: if anything goes wrong here the account is still created.
create or replace function public.record_signup_signatures() returns trigger
language plpgsql security definer set search_path = public as $$
declare k text; v text; ua text;
begin
  begin
    ua := left(coalesce(new.raw_user_meta_data->>'signing_agent', ''), 300);
    for k, v in
      select key, value from jsonb_each_text(coalesce(new.raw_user_meta_data->'signatures', '{}'::jsonb))
    loop
      insert into public.document_signatures (user_id, document_id, signed_name, user_agent)
      values (new.id, k::uuid, v, nullif(ua, ''))
      on conflict do nothing;
    end loop;
  exception when others then
    null;
  end;
  return new;
end $$;

drop trigger if exists on_auth_user_signatures on auth.users;
create trigger on_auth_user_signatures after insert on auth.users
  for each row execute function public.record_signup_signatures();

-- ---------------------------------------------------------------------------
-- 2. Artist Agreement (new version; the placeholder is kept but no longer current)
-- ---------------------------------------------------------------------------
do $do$
declare v int;
begin
  select coalesce(max(version), 0) + 1 into v from public.legal_documents where slug = 'artist-agreement';
  update public.legal_documents set is_current = false where slug = 'artist-agreement';
  insert into public.legal_documents (slug, title, version, body, is_current)
  values ('artist-agreement', 'Artist Agreement', v, $body$ARTIST–ART COMPANY

CONSIGNMENT, EXHIBITION & SERVICES AGREEMENT
Governing the Consignment, Sale, Exhibition & Licensing of Artworks
COMPANY (Consignee): Difinearts Collective L.L.P, having its registered office at 100 Shivalik Apartments, Alaknanda, New Delhi 110019.
ARTIST (Consignor): The artist whose full name, email address, phone number and city are recorded in the artist's account on the DIFinearts artist portal, and who signs this Agreement electronically on the portal.
THIS ARTIST–DIFINEARTS COLLECTIVE L.L.P COMPANY CONSIGNMENT, EXHIBITION AND SERVICES AGREEMENT (hereinafter referred to as the "Agreement") is entered into electronically on the date on which the Artist signs it on the DIFinearts artist portal, as recorded in the signature record (the "Effective Date"), by and between the Difinearts Collective L.L.P Company and the Artist, collectively referred to as the "Parties" and individually as a "Party." and Difinearts Collective L.L.P shall also be referred to as the “Company” or “Art Company” throughout this agreement.

RECITALS
WHEREAS, the Difinearts Collective L.L.P Company is engaged in the business of curating, promoting, exhibiting, and selling fine art, paintings, sculptures, and other artistic works, including through gallery exhibitions, online platforms, art fairs, corporate sales, and private client engagements;
WHEREAS, the Artist is a professional creator of original artworks and desires to consign certain artworks to the Difinearts Collective L.L.P Company for purposes of exhibition, promotion, and sale, on the terms and conditions hereinafter set forth;
WHEREAS, the Difinearts Collective L.L.P Company desires to accept such artworks on consignment and to provide related marketing, exhibition, logistical, and sales services in furtherance of the Artist's commercial interests;
NOW, THEREFORE, in consideration of the mutual covenants, representations, and promises herein, and for other good and valuable consideration, the receipt and sufficiency of which are hereby acknowledged, the Parties agree as follows:

ARTICLE 1: DEFINITIONS AND INTERPRETATION

1.1 Definitions
For the purposes of this Agreement, the following terms shall have the meanings ascribed to them below:

"Artwork(s)": Any painting, sculpture, photograph, mixed-media work, print, digital art, or other original artistic creation consigned by the Artist to the Difinearts Collective L.L.P Company pursuant to this Agreement, as described in Schedule A.
"Consignment": The bailment of Artwork(s) by the Artist to the Art Company for the sole purpose of exhibition, marketing, sale, rental, and lease, title to the Artwork remaining with the Artist until a Sale is completed and full payment remitted.
"Private Consignment": The Artist's act of privately and confidentially consigning a specific Artwork to the Art Company for sale to a named or category-specific private buyer, subject to terms agreed in a separate Private Consignment Addendum (Schedule B).
"Company Consignment": The Art Company's internal arrangement to hold, market, display, and sell the consigned Artwork through its gallery, exhibitions, digital platforms, or dealer network.
"Consignee": The Art Company receiving Artwork(s) for purposes of exhibition and sale.
"Consignor": The Artist delivering Artwork(s) under this Agreement.
"Commission": The percentage of the Net Sale Price retained by the Art Company as compensation for its services, as specified in Schedule C.
"Net Sale Price": The gross sale proceeds actually received by the Art Company from a buyer, less any applicable taxes, transaction fees, auction levies, and agreed deductions.
"Exhibition Period": The duration during which the Artwork(s) are displayed by the Art Company, as specified in Schedule A.
"Delivery Date": The date on which the Artwork(s) are physically received by the Art Company, evidenced by the Condition Report.
"Return Date": The date by which the Art Company must return unsold Artwork(s) to the Artist, as specified in Schedule A.
"Condition Report": A detailed written record, with photographs, documenting the physical state of the Artwork at the time of delivery and return.
"Receiving Order": A written acknowledgment issued by the Difinearts Collective L.L.P Company upon accepting physical delivery of Artwork(s), confirming quantity, identification, and condition.
"Personal Sale": A sale of the Artwork by the Artist directly to a buyer, independent of the Difinearts Collective L.L.P Company sales process.
"Licensing Right": The limited, non-exclusive authority granted to the Art Company to use the Artist's name, image of Artwork, and related materials for promotional purposes as provided herein.
"Moral Rights": The right of the Artist to be identified as the creator of the Artwork and to object to its derogatory treatment, as recognised under the Copyright Act, 1957 (India).
"Transfer of Ownership": The legal conveyance of title to and property in an Artwork from the Artist (through the Difinearts Collective L.L.P Company as agent) to a buyer, effective only upon receipt of full payment.
"GST": Goods and Services Tax as applicable under the laws of India.
"Force Majeure": Any event beyond a Party's reasonable control, including natural disasters, war, pandemic, government action, or civil unrest.
"Originality Certificate": A written declaration signed by the Artist attesting that the Artwork is an original creation, not a reproduction or copy.

1.2 Interpretation
References to "writing" include email correspondence between designated representatives.
Headings are for convenience only and shall not affect interpretation.
Words in singular include the plural and vice versa, unless context otherwise requires.
Any reference to a statute includes any amendment or re-enactment thereof.

ARTICLE 2: CONSIGNMENT AND SCOPE OF ENGAGEMENT

2.1 Appointment and Acceptance
The Artist hereby consigns to the Difinearts Collective L.L.P Company, and the Difinearts Collective L.L.P Company hereby accepts on consignment, the Artwork(s) described in Schedule A attached hereto. The Difinearts Collective L.L.P Company is appointed as the Artist's non-exclusive sales and exhibition agent within the Territory specified in Schedule A, for the Exhibition Period therein stated, for the sole purpose of exhibiting, marketing, and facilitating the sale, rental or lease of the Artwork(s) on the terms herein.

2.2 Nature of Consignment; No Transfer of Title
The consignment of Artwork(s) to the Art Company constitutes a bailment and not a sale or transfer of title. The Artist retains absolute title to and ownership of each Artwork at all times until a Sale is completed and the full Net Sale Price (less Commission) is remitted to the Artist in accordance with Article 8. The Difinearts Collective L.L.P Company holds the Artwork(s) as bailee and fiduciary of the Artist and shall not pledge, encumber, mortgage, or create any lien or security interest over the Artwork(s).

2.3 Scope of Services by Difinearts Collective L.L.P Company
During the Exhibition Period, the Difinearts Collective L.L.P Company shall, in its professional capacity, undertake the following services:
Display and exhibit the Artwork(s) at its gallery premises or designated exhibition venues as specified in Schedule A, in a manner befitting fine art of comparable quality.
Actively market the Artwork(s) through printed catalogues, digital media, social platforms, press releases, and participation in art fairs, where applicable.
Negotiate sale prices with prospective buyers in consultation with the Artist, subject to the Minimum Sale Price set in Schedule A and Schedule C.
Collect payment from buyers, issue receipts, and remit the Artist's share within the timelines prescribed in Article 8.
Maintain proper records of all inquiries, offers, and sales relating to the consigned Artwork(s).
Provide monthly status reports to the Artist regarding inquiries, exhibition attendance, and offers received.

2.4 Exclusivity
Unless stated as 'Exclusive' in Schedule A, this consignment is non-exclusive, and the Artist retains the right to consign the same Artwork(s) to other galleries or sell directly, subject to the notification obligations under Article 9 (Personal Sale).

2.5 Rental and Lease Placement
Where the box for rental/lease placement is ticked against an Artwork in Schedule A, the Artist also authorises the Difinearts Collective L.L.P Company, during the Exhibition Period, to offer that Artwork for rental or lease to its customers, including for display at the customer's premises, under the Company's standard Art Lease, Rent & Sale Agreement. Notwithstanding Article 5.3, no further consent of the Artist is needed for such placement. Title to the Artwork remains with the Artist throughout any rental or lease.
Before placing an Artwork with a customer, the Company shall (i) receive the security amount and evidence of insurance required under that agreement, and (ii) ensure the Artwork is insured for not less than its appraised value under a policy that names the Artist as Additional Insured and Loss Payee, as required by Article 13.1. The Company remains responsible to the Artist under Articles 7, 13 and 14 for the Artwork while it is with a customer.

ARTICLE 3: ORIGINALITY CERTIFICATE AND AUTHENTICITY

3.1 Warranty of Originality
The Artist warrants and represents to the Difinearts Collective L.L.P Company, as an essential condition of this Agreement, that:
• Each Artwork consigned hereunder is an original creation of the Artist, solely conceived, designed, and executed by the Artist.
• No Artwork is a copy, reproduction, or derivative work of any third party's intellectual property, unless expressly disclosed in writing at the time of consignment.
• The Artist is the sole and undivided legal owner of the Artwork and has full right, power, and authority to enter into this Agreement and to consign the Artwork for sale.
• No Artwork is subject to any prior consignment, pledge, mortgage, lien, or encumbrance of any kind.
• No outstanding claims, litigation, or disputes exist in relation to the Artwork's ownership, provenance, or authenticity.

3.2 Originality Certificate
Simultaneously with the delivery of each Artwork, the Artist shall execute and deliver to the Difinearts Collective L.L.P Company an Originality Certificate in the form set out in Schedule D. The Originality Certificate shall contain: (i) the Artist's full name and signature; (ii) the title, medium, dimensions, and year of creation of the Artwork; (iii) a declaration that the Artwork is wholly original; and (iv) the unique reference number assigned to the Artwork under Schedule A. The Difinearts Collective L.L.P Company shall retain the Originality Certificate and provide a copy to the buyer upon sale.

3.3 Provenance Documentation
Where the Artwork has a documented exhibition, collection, or publication history, the Artist shall provide all available provenance documentation including catalogues exhibition receipts, prior invoices of sale, or expert opinions. The Difinearts Collective L.L.P Company may, at its own cost, obtain an independent appraisal or authentication opinion for high-value works.

3.4 Indemnity for Breach of Authenticity Warranty
In the event that any representation under Article 3.1 is found to be false, inaccurate, or misleading, the Artist shall indemnify and hold the Difinearts Collective L.L.P Company harmless against all claims, losses, damages, costs (including legal fees), refunds paid to buyers, and reputational harm arising therefrom. This obligation shall survive termination of the Agreement.

ARTICLE 4: CONDITION OF DELIVERY AND RECEIVING ORDER

4.1 Preparation and Packing
Prior to delivery, the Artist shall ensure that each Artwork is:
Securely packed using archival and acid-free materials appropriate to the medium and dimensions of the work.
Protected with corner guards, foam padding, and outer crating as required for safe transport.
Accompanied by all documentation including the Originality Certificate (Article 3.2), Schedule A listing, and any provenance documents; and clearly labelled on the reverse with the Artist's name, title, year, dimensions, and the unique Schedule A reference number.

4.2 Delivery Timeline
The Artist shall deliver the Artwork(s) to the Difinearts Collective L.L.P Company designated premises or such other location as agreed in writing, within seven (7) days prior to the commencement of the Exhibition Period stated in Schedule A, unless the Parties otherwise agree in writing. Delivery shall be deemed complete only upon execution of the Condition Report (Article 4.4) and issuance of the Receiving Order (Article 4.5).

4.3 Delivery Charges
(a) Delivery Charges from Artist to Difinearts Collective L.L.P Company: All costs associated with the packing, transportation, insurance in transit, customs clearance (if applicable), and delivery of Artwork(s) from the Artist's studio or residence to the Difinearts Collective L.L.P Company's premises shall be borne exclusively by the Artist, unless expressly agreed otherwise in Schedule C.
(b) Return Delivery Charges: All costs associated with the return of unsold Artwork(s) from the Difinearts Collective L.L.P Company to the Artist upon expiry or termination of the consignment shall be borne by the Difinearts Collective L.L.P Company, unless Schedule C specifies a different Party by mutual agreement. In the event of the Artist's cancellation of the consignment prior to the scheduled Return Date, the Artist shall bear all return delivery costs.
(c) Third-Party Exhibition Delivery Charges: Where Artwork(s) are transported to a third-party exhibition venue arranged by the Difinearts Collective L.L.P Company or Art Company, all such transport, installation, de-installation, and return logistics costs shall be borne by the Difinearts Collective L.L.P Company unless the Parties agree in writing to a different allocation.
(d) Insurance in Transit: Each Party shall ensure that transit insurance covering the full appraised value of the Artwork(s) is in place for delivery and return legs under their respective responsibility. Proof of such insurance shall be provided to the other Party prior to commencement of transit.

4.4 Condition Report
Upon physical delivery, a Condition Report shall be completed jointly by an authorised representative of each Party, in the format prescribed in Schedule E. The Condition Report shall include: (i) highresolution photographs of the front, back, and all four corners of the Artwork; (ii) close-up photographs of any existing defects, cracks, abrasions, or discolouration; (iii) notation of frame condition, mounting integrity, and backing; and (iv) confirmation of environmental conditions at the receiving site. Both Parties shall sign the Condition Report; the Artist shall be entitled to one signed copy.
The Difinearts Collective L.L.P Company shall have a period of twenty-four (24) hours from physical delivery to identify and report any concealed or hidden damage not apparent on the exterior of the packaging. Failure to report within this period shall constitute the Difinearts Collective L.L.P Company's acceptance of the Artwork in the condition recorded in the Condition Report.

4.5 Receiving Order (Acknowledgment of Receipt)
Within forty-eight (48) hours of taking physical possession of the Artwork(s), the Difinearts Collective L.L.P Company shall issue a formal Receiving Order to the Artist in writing, which shall contain:
The unique reference number assigned to each Artwork as per Schedule A.
The title, medium, dimensions, and appraised value of each Artwork.
The date and time of delivery.
A statement confirming that the Artwork has been received in the condition recorded in the Condition Report.
The signature of the Difinearts Collective L.L.P Company's authorised representative.
The Receiving Order shall constitute the Difinearts Collective L.L.P Company's formal acknowledgment of receipt and its assumption of custody of the Artwork(s) as bailee.

4.6 Shipping and Dispatch
Once the Artwork is ready for dispatch (packed, labelled, and documented), shipping/dispatch shall be initiated within forty-eight (48) hours of the Difinearts Collective L.L.P Company's confirmation of readiness, unless a Force Majeure event prevents dispatch.
The Difinearts Collective L.L.P Company shall use a professional fine-art courier or logistics service with all-risk transit insurance for all shipments. Shipping documentation, including airway bills or transport receipts, shall be shared with the Artist within twenty-four (24) hours of dispatch.

4.7 Delivery in 72 Hours — Exhibition-Ready Obligation
Notwithstanding Article 4.2, if the Difinearts Collective L.L.P Company requires delivery of Artwork(s) for a confirmed exhibition, auction, or event, it may invoke the '72-Hour Delivery Protocol' by providing the Artist with written notice specifying: (i) the exhibition/event name, (ii) the required delivery location, and (iii) the required delivery deadline, which shall be no less than seventy-two (72) hours from the date of such notice. Upon invocation of the 72-Hour Delivery Protocol:
The Artist agrees to use best efforts to arrange secure transit and delivery within the prescribed 72hour window.
The Difinearts Collective L.L.P Company shall bear all express delivery charges, insurance, and installation costs arising from such expedited delivery.
The Difinearts Collective L.L.P Company shall issue the Condition Report and Receiving Order within twelve (12) hours of receipt under the 72-Hour Delivery Protocol.
Any delay in delivery by the Artist under this Protocol, beyond the 72-hour window without prior written notice, shall entitle the Art Company to recover documented losses from the Artist arising from the delay, subject to a maximum cap of INR [Insert Amount].

4.8 Delay by the Artist
In the event the Artist fails to make the Artwork available for collection or delivery within the time specified in the Schedule A or the Receiving Order, such failure shall constitute an "Artist Delay." Upon an Artist Delay, the Artist shall be liable to pay the Difinearts Collective L.L.P Company a daily compensation of INR [_____] (Rupees ______________ only) for each working day of delay, up to a maximum of ten (10) working days.
If the Artist Delay exceeds seven (7) working days without written explanation, the Difinearts Collective L.L.P Company may remove the Artwork from the Exhibition schedule or Transaction Schedule without further liability.

4.9 Exclusions
Penalties under this Article shall not apply where delay is caused by: (a) a Force Majeure event duly notified in writing within forty-eight (48) hours of occurrence; (b) damage in transit attributable to the other Party's logistics arrangements; or (c) any government-imposed restriction on movement of goods.

4.10 Penalty for Exhibition Day Non-Delivery
Failure to deliver and install an Artwork designated for exhibition before the Exhibition Day shall attract a penalty of INR [_____] per Artwork per day, in addition to any other remedies available to the non-defaulting Party under this Agreement or applicable law.

ARTICLE 5: EXHIBITION — SCHEDULE AND MANAGEMENT

5.1 Exhibition Day and Receiving Schedule
The Difinearts Collective L.L.P Company shall notify the Artist in writing of the confirmed Exhibition Day(s), being the date(s) on which the Artwork(s) will be unveiled for public or private viewing, at least fifteen (15) days in advance. The notification shall include: (i) the name and address of the exhibition venue; (ii) the exhibition dates and hours; (iii) the specific works confirmed for display;
(iv) any co-exhibiting artists; and (v) the expected audience profile.

5.2 Placement and Display
The Difinearts Collective L.L.P Company shall, in its professional discretion, determine the placement, lighting, and grouping of the Artwork(s) within the exhibition space. The Difinearts Collective L.L.P Company shall consult the Artist regarding placement preferences where practicable, and shall endeavour to display the Artwork(s) in the manner most conducive to their sale and aesthetic appreciation. No Artwork shall be displayed alongside works that may be prejudicial to the Artist's reputation.

5.3 Duration of Exhibition
The Exhibition Period, and the Return Date upon which the Difinearts Collective L.L.P Company must make unsold Artwork(s) available for collection by the Artist, are as set out in Schedule A. The Difinearts Collective L.L.P Company shall not, except for placements with customers under Article 2.5, extend the Exhibition Period or exhibit the Artwork(s) at venues other than those specified without the Artist's prior written consent.

5.4 Artist's Right to Attend
The Artist shall have the right to attend any public opening or private viewing of the exhibition. The Difinearts Collective L.L.P Company shall issue a formal invitation to the Artist for all such events not less than seven (7) days in advance.

ARTICLE 6A: MINIMUM INVENTORY, SHOWCASE OBLIGATION AND REPLACEMENT

6A.1 Minimum Artwork Requirement:
The Artist shall, at all times during the Exhibition Period and display add, maintain a minimum inventory of five (5) original Artwork(s) with the Difinearts Collective L.L.P Company for the purpose of exhibition, showcase, sale, and professional reference. Such Artwork(s) shall be listed and described in Schedule A of this Agreement.

6A.2 Showcase Quality and Consistency:
The Artist agrees that the Artwork(s) provided shall be of consistent artistic quality, style, and standard suitable for commercial display, gallery exhibitions, and client presentations. The Difinearts Collective L.L.P Company shall have the right to reject any Artwork not meeting reasonable professional standards.

6A.3 Replacement and Backup Artwork Obligation:
The Artist shall maintain and keep ready at least one (1) to two (2) additional Artwork(s) as backup inventory (“Replacement Artwork”), which shall be of similar theme, size, medium, or artistic value, to be supplied immediately in case of:
(i) sale of any Artwork;
(ii) damage, withdrawal, or rejection of any Artwork; or
(iii) requirement for urgent exhibition or client demand.
Such replacement shall be delivered within three (3) days or within 72 hours in case of urgent exhibition requirements notified by the Difinearts Collective L.L.P Company.

6A.4 Continuous Availability Obligation:
The Artist shall ensure that at no point the number of available Artwork(s) with the Difinearts Collective L.L.P Company falls below the minimum requirement of five (5). Failure to maintain such minimum inventory shall constitute a material breach of this Agreement.

6A.5 Penalty for Non-Compliance:
In the event the Artist fails to:
• maintain the minimum number of Artwork(s), or provide timely replacement Artwork(s), the Artist shall be liable to pay a penalty of INR [5,000–10,000] per day per Artwork, subject to a maximum of INR [___], for the period of default.

6A.6 Right to Procure or Adjust:
In case of continued failure beyond three (3) days, the Difinearts Collective L.L.P Company shall have the right to:
(i) suspend display or promotional activities of the Artist;
(ii) recover any business loss arising from missed exhibitions or sales opportunities; and/or
(iii) terminate this Agreement for material breach.

6A.7 Smart Work / Showcase Enhancement:
The Artist shall, upon reasonable request by the Difinearts Collective L.L.P Company, provide additional “smart work” or showcase pieces, including experimental, trending, or custom artworks suited for exhibitions, digital promotion, or premium clients, without unreasonable delay, subject to mutually agreed commercial terms.

ARTICLE 6: QUALITY ASSURANCE AND CARE OF ARTWORK

6.1 Storage and Environmental Standards
During the consignment period, the Difinearts Collective L.L.P Company shall maintain the Artwork(s) in conditions appropriate to fine art preservation, including:
Relative Humidity between 45% and 55%.
Temperature between 18°C and 22°C (65°F to 72°F).
No direct natural sunlight or UV-emitting artificial lighting on the Artwork surface.
Lighting not exceeding 200 LUX intensity on the Artwork surface.
A secure, climate-controlled storage space for Artworks not on active display.

6.2 Prohibited Acts
The Difinearts Collective L.L.P Company shall not, under any circumstances and without the Artist's prior written consent: (i) clean, dust with chemical agents, varnish, reframe, restore, or apply any treatment to the Artwork; (ii) affix stickers, labels, or price tags directly to the surface of the Artwork;
(iii) remove or alter any artist's signature, inscription, or label on the Artwork; or (iv) display the Artwork in a manner that may cause physical or aesthetic harm.

6.3 Right of Inspection
The Artist shall have the right, upon providing forty-eight (48) hours' prior written notice, to physically inspect the Artwork(s) at the Difinearts Collective L.L.P Company's premises or storage facility at any time during the consignment period. The Art Company shall promptly notify the Artist of any damage, deterioration, or Quality Issue discovered during the consignment period, regardless of cause.

ARTICLE 7: RETURN OF ARTWORK UPON TERMINATION OR EXPIRY

7.1 Return Obligations
Upon the expiry of the Exhibition Period, the termination of this Agreement, or upon the Artist's written demand (subject to Article 7.2), the Difinearts Collective L.L.P Company shall make all unsold Artwork(s) available for collection by the Artist within five (5) business days. The Difinearts Collective L.L.P Company shall return the Artwork(s) in the same condition as received, as documented in the Condition Report.

7.2 Return Condition Report
Upon return, a joint Condition Report shall be completed by both Parties. If any damage, deterioration, loss, or discrepancy not attributable to normal aging is identified, the Difinearts Collective L.L.P Company shall be liable for the full cost of professional restoration plus any diminution in the Artwork's appraised value. Such liability shall be due and payable within fourteen (14) days of the Difinearts Collective L.L.P Company's receipt of a written invoice from the Artist.

7.3 Failure to Return
If the Difinearts Collective L.L.P Company fails to return the Artwork(s) within the prescribed period, the Artist shall be entitled to: (i) claim the full appraised value of the unreturned Artwork as set in Schedule A; (ii) seek injunctive relief and specific performance; and (iii) recover all legal costs and enforcement expenses from the Difinearts Collective L.L.P Company.

ARTICLE 8: FINANCIAL TERMS, COMMISSION, AND REMITTANCE

8.1 Minimum Sale Price
The Difinearts Collective L.L.P Company shall not sell any Artwork below the Minimum Sale Price specified for that Artwork in Schedule C without the Artist's prior written consent. Any sale executed below the Minimum Sale Price without such consent shall oblige the Art Company to remit the full Minimum Sale Price to the Artist, absorbing the shortfall from its own Commission.

8.2 Remittance to Artist
The Difinearts Collective L.L.P Company shall remit the Artist's Share (Net Sale Price) within thirty (30) days of receipt of cleared funds from the buyer. Remittance shall be made by bank transfer to the bank account specified by the Artist in writing. The Difinearts Collective L.L.P Company shall simultaneously provide the Artist with a written Sale Statement specifying: the buyer's category (anonymous/corporate/private), date of sale, gross sale price, applicable deductions, Commission, and net amount remitted.

8.3 Late Payment
In the event of late remittance beyond the thirty (30) day period, interest shall accrue on the outstanding amount at the rate of 1.5% per month (eighteen percent per annum), computed from the due date to the date of actual payment.

8.4 Taxes and GST
GST shall be charged in accordance with applicable Indian law under HSN Code 9701. The Parties shall comply with all GST filing, TDS deduction, and input tax credit obligations under applicable law. The Difinearts Collective L.L.P Company shall provide the Artist with all relevant tax documentation, including GST invoices and TDS certificates, as required.

8.5 Rental and Lease Income
Where an Artwork is rented or leased, the Company shall pay the Artist the share of net rental or lease charges recorded in Schedule C (being the charges actually received, less GST and any agreed deductions). Payment shall be made within thirty (30) days after the end of each calendar quarter in which charges are received, together with a written statement showing the Artwork, the customer category, the charges received and the deductions made. Article 8.3 (Late Payment) applies to this clause.

ARTICLE 9: PERSONAL SALE BY THE ARTIST

9.1 Artist's Right to Personal Sale
The Artist retains at all times the right to sell any consigned Artwork directly to a buyer (a 'Personal Sale'), provided that:
The Artist provides the Difinearts Collective L.L.P Company with at least seven (7) days' prior written notice of the intended Personal Sale, specifying the Artwork's reference number and the proposed sale price.
The proposed sale price is not less than the Minimum Sale Price set in Schedule C.
The Artist reimburses the Difinearts Collective L.L.P Company for all documented marketing, exhibition, insurance, and storage costs incurred by the Difinearts Collective L.L.P Company in respect of that Artwork, as evidenced by receipts.

9.2 Prohibition on Circumvention
The Artist shall not, during the consignment period, privately sell or transfer title to any consigned Artwork to any person introduced by or through the Difinearts Collective L.L.P Company's exhibition or marketing activities, without full payment. The Artist's sale to any such person shall be deemed a Circumvented Sale, entitling the Art Company to the full Commission as if the sale had been made through it.

ARTICLE 10: EMPANELMENT OF ARTIST AND NO GUARANTEE OF REMUNERATION

10.1 Empanelment:
The Artist is hereby empanelled with the Difinearts Collective L.L.P Company on a non-exclusive basis for the purpose of exhibition, promotion, consignment, and potential sale of Artwork(s), subject to the terms and conditions of this Agreement. Such empanelment shall enable the Artist to be considered for exhibitions, projects, client requirements, and commercial opportunities as may arise from time to time.

10.2 No Guarantee of Work or Engagement:
The Artist expressly acknowledges that empanelment under this Agreement does not create any obligation on the Difinearts Collective L.L.P Company to provide a minimum number of exhibitions, assignments, sales opportunities, or engagements.

10.3 No Guaranteed Remuneration / Fees:
It is specifically agreed that this empanelment does not create guarantee any fixed remuneration, retainership fee, minimum earnings, or assured income to the Artist. No payment shall be made to the Artist merely by virtue of empanelment or execution of this Agreement.

10.4 Payment Only Upon Actual Sale or Agreed Assignment:
The Artist shall be entitled to payment only in the event of actual sale of Artwork(s), receipt of rental or lease income under Article 8.5, or upon execution of a specific assignment, commission, or project, and strictly in accordance with the financial terms, commission structure, and payment provisions set out in this Agreement or any separate written addendum.

10.5 Independent Professional Relationship:
The empanelment of the Artist shall not be construed as creating any relationship of employeremployee, partnership, joint venture, or agency. The Artist shall act as an independent professional contributor.

10.6 Inventory and Showcase Compliance:
The continuation of empanelment shall be subject to the Artist maintaining the minimum required Artwork inventory (minimum five (5) Artwork(s)) and providing timely replacement Artwork(s) as per the terms of this Agreement. Any deficiency in inventory or failure to provide “Replacement Artwork” shall be treated as a performance deficiency.

10.7 Grounds for Suspension or Removal from Panel:
The Difinearts Collective L.L.P Company may, at its sole discretion, suspend or remove the Artist from empanelment, upon occurrence of:
(i) Repeated failure to maintain minimum inventory or replacement obligations;
(ii) breach of any material term of this Agreement;
(iii) misconduct, misrepresentation, or reputational harm;
(iv) circumstances leading to blacklisting under this Agreement.

10.8 No Claim for Non-Allocation of Work:
The Artist shall have no claim, demand, or right of action against the Difinearts Collective L.L.P Company for non-allocation of work, lack of sales, or absence of commercial opportunities during the term of empanelment.

10.9 Effect of De-empanelment:
Upon removal, all associations, listings, and promotions cease immediately. The Artist waives any claim against the Art Company for lack of opportunities or non-allocation of work. Serious breaches leading to removal may also result in formal blacklisting.

ARTICLE 11: INTELLECTUAL PROPERTY, MORAL RIGHTS AND LICENSING

11.1 Retention of Copyright
The consignment of Artwork(s) to the Difinearts Collective L.L.P Company does not, under any circumstances, constitute a transfer, assignment, or licence of the Artist's copyright in the Artwork(s).
All copyright, including reproduction rights, digital rights, and derivative work rights, remain exclusively vested in the Artist pursuant to the Copyright Act, 1957 (India) and applicable international conventions.

11.2 Licensing Rights Granted to Difinearts Collective L.L.P Company
The Artist hereby grants to the Difinearts Collective L.L.P Company a limited, non-exclusive, nontransferable, royalty-free licence during the Exhibition Period to:
Reproduce photographic images of the Artwork(s) in catalogues, brochures, price lists, and the Difinearts Collective L.L.P Company's website and social media platforms, solely for the purpose of promoting and marketing the Artwork(s) for sale, rental, or lease.
Display the Artist's name, biographical note (as approved in writing by the Artist), and images of the Artwork(s) in promotional and press materials.
Include the Artwork(s) in exhibition invitations, digital publications, and press releases.
This licence expires automatically upon termination of the consignment or the return of the relevant Artwork(s), whichever is earlier. The Difinearts Collective L.L.P Company shall not sub-license, assign, or share this licence with any third party without the Artist's written consent.

11.3 Prohibited Uses
The Difinearts Collective L.L.P Company shall not, under any circumstances: (i) reproduce or print the Artwork image for commercial merchandise, posters, or licensed products without a separate written agreement; (ii) use the Artwork image in any advertising, political material, or any context that may be prejudicial to the Artist's reputation; (iii) make any digital alterations to the Artwork's image; or (iv) continue to use the Artwork image in any form after expiry of the licence.

11.4 Moral Rights
The Difinearts Collective L.L.P Company acknowledges the Artist's inalienable moral rights under Section 57 of the Copyright Act, 1957, including: (i) the right of attribution — the Artist shall be credited by full name in all exhibition materials, catalogues, and sale documents; and (ii) the right of integrity — the Art Company shall not subject the Artwork to any distortion, mutilation, modification, or act prejudicial to the Artist's honour or reputation.

ARTICLE 12: TRANSFER OF OWNERSHIP — LEGAL FRAMEWORK

12.1 Title Retained Until Full Payment
Notwithstanding the physical delivery of any Artwork to a buyer, absolute title to and ownership of the Artwork shall not pass to the buyer until:
The Difinearts Collective L.L.P Company has received the full agreed sale price in cleared, irrevocable funds from the buyer; and The Difinearts Collective L.L.P Company has confirmed such receipt in writing to both the buyer and the Artist.
Until the foregoing conditions are satisfied, the Difinearts Collective L.L.P Company holds any partpayment received as trustee for the Artist. The Art Company shall maintain a segregated account for Artwork sale proceeds and shall not commingle them with its own funds.

12.2 Documentation of Transfer
Upon completion of a sale, the Difinearts Collective L.L.P Company shall promptly issue to the buyer:
(i) a Sale Invoice bearing the Difinearts Collective L.L.P Company 's and Artist's details, the Artwork's title, medium, dimensions, sale price, and GST details; (ii) a Transfer of Ownership Certificate in the form prescribed in Schedule F, signed by the Difinearts Collective L.L.P Company as the Artist's authorised agent; (iii) the Originality Certificate (original copy); and (iv) any provenance documentation provided by the Artist.

12.3 Risk of Loss
Risk of loss, damage, or destruction of the Artwork shall pass to the buyer upon physical delivery of the Artwork to the buyer or the buyer's designated transporter, as the case may be, and not before.
Prior to such delivery, the Difinearts Collective L.L.P Company bears full responsibility for the Artwork as bailee under Article 2.2.

12.4 Security Interest and Reservation of Title
The Difinearts Collective L.L.P Company shall, at the Artist's request, assist in filing any applicable registration under Indian law to perfect the Artist's reservation of title interest in the Artwork prior to full payment by the buyer. The Art Company represents that it has no authority to, and shall not, pledge, encumber, or grant any security interest over the Artwork(s) to any third party.

12.5 Transfer to Third-Party Institutions
In the event that a sale is to a museum, public institution, or non-profit entity, the Difinearts Collective L.L.P Company shall obtain the Artist's prior written consent before concluding any such transaction.
Such consent shall not be unreasonably withheld, but the Artist may impose reasonable conditions on the use, display, and attribution of the Artwork.

ARTICLE 13: INSURANCE AND LIABILITY

13.1 Insurance by Difinearts Collective L.L.P Company
From the Delivery Date until the Return Date or the date of sale to a buyer, the Difinearts Collective L.L.P Company shall maintain an all-risk, wall-to-wall insurance policy covering each Artwork at its full appraised value as stated in Schedule A. The Artist shall be named as Additional Insured and Loss Payee. The Difinearts Collective L.L.P Company shall provide the Artist with a Certificate of Insurance within seven (7) days of the Delivery Date.

13.2 Total Loss
In the event of total loss or destruction of any Artwork, the Difinearts Collective L.L.P Company shall pay to the Artist the full appraised value stated in Schedule A, regardless of the insurance proceeds received.

ARTICLE 14: DEFAULT AND REMEDIES

14.1 Events of Default by Difinearts Collective L.L.P Company
Each of the following shall constitute an Event of Default by the Art Company:
Failure to remit the Artist's Share within the period prescribed in Article 8.2.
Failure to maintain insurance as required under Article 13.
Unauthorised sale, pledge, or encumbrance of the Artwork(s).
Failure to return the Artwork(s) upon the Return Date or upon demand.
Material breach of any representation, warranty, or obligation herein.

14.2 Remedies
Upon an Event of Default, the Artist may, without prejudice to any other remedy: (i) immediately demand the return of all Artwork(s); (ii) claim the full appraised value plus damages; (iii) seek injunctive relief; and (iv) terminate this Agreement forthwith by written notice.

ARTICLE 15: TERM AND TERMINATION

15.1 Term
This Agreement shall commence on the Effective Date and, unless earlier terminated, shall continue until the Return Date specified in Schedule A, unless renewed by mutual written agreement.

15.2 Termination for Convenience
Either Party may terminate this Agreement upon thirty (30) days' prior written notice, provided that:
(i) all amounts due to the Artist have been remitted; and (ii) all unsold Artwork(s) are returned to the Artist within the notice period.

15.3 Termination for Cause
Either Party may terminate this Agreement immediately upon written notice in the event of: (i) a material breach by the other Party that is not cured within fifteen (15) days of written notice; (ii)
insolvency, bankruptcy, or the appointment of a receiver; or (iii) fraud, wilful misconduct, or gross negligence.

ARTICLE 16: POST-TERMINATION RESTRICTIONS, CONFIDENTIALITY AND LIQUIDATED DAMAGES

Upon termination or expiry of this Agreement for any reason whatsoever, the Artist hereby agrees and undertakes that:

16.1 Limited Non-Compete (Reasonable Restriction):
The Artist agrees that for a period of two (2) years from the date of termination, the Artist shall not directly engage in or provide substantially similar services to the same clients, collectors, or business contacts introduced by the Difinearts Collective L.L.P Company, within the Territory defined in Schedule A, without prior written consent of the Difinearts Collective L.L.P Company. “This restriction is limited in scope, geography, and duration to ensure enforceability under applicable Indian law.”

16.2 Non-solicitation:
The Artist shall not solicit, approach, or engage with any clients, buyers, collectors, or business contacts introduced by or associated with the Art Company during the term of this Agreement, for a period of two (2) years post-termination.

16.3 Restriction on Association with Competitors:
In the event of termination initiated by the Artist without cause or in breach of this Agreement, the Artist shall further be restricted from joining or collaborating with any competing art business or gallery for a period of three (3) years from the date of termination.

16.4 Confidentiality Obligation:
The Artist shall maintain strict confidentiality and shall not disclose, use, reproduce, or exploit any confidential information of the Art Company, including but not limited to client databases, pricing structures, commission models, marketing strategies, and business operations, both during the term and for a period of three (3) years after termination.

16.5 Protection of Trade Connections (In lieu of absolute restraint):
The Parties agree that this clause does not impose a blanket restriction on the Artist’s profession but is strictly limited to protecting the Difinearts Collective L.L.P Company’s legitimate business interests, goodwill, and trade connections, and shall be interpreted accordingly to remain valid under Section 27 of the Indian Contract Act, 1872.

16.6 Liquidated Damages:
In the event of breach of this clause, the Artist shall be liable to pay liquidated damages of ₹25,00,000/- (Rupees Twenty-Five Lakhs only) to the Difinearts Collective L.L.P Company. The Parties agree that this amount represents a genuine pre-estimate of loss and is not a penalty.

16.7 Injunctive Relief:
The Difinearts Collective L.L.P Company shall, in addition to damages, be entitled to seek injunction and interim relief under Section 9 of the Arbitration and Conciliation Act, 1996, to restrain such breach.

16.8 Survival:
The provisions of this clause shall survive termination of this Agreement.

ARTICLE 17: DISPUTE RESOLUTION AND GOVERNING LAW

17.1 Amicable Resolution
In the event of any dispute arising from this Agreement, the Parties shall first attempt to resolve the matter amicably through direct negotiation within thirty (30) days of written notice of the dispute.

17.2 Arbitration
If the dispute is not resolved amicably, it shall be referred to binding arbitration under the Arbitration and Conciliation Act, 1996 (India), before a sole arbitrator mutually appointed by the Parties, failing which by the competent court. The seat of arbitration shall be New Delhi, India. The language of arbitration shall be English.

17.3 Governing Law
This Agreement shall be governed by and construed in accordance with the laws of the Republic of India. The courts of New Delhi shall have exclusive jurisdiction over any matter not referred to arbitration.

ARTICLE 18: BLACKLISTING AND SUSPENSION OF ARTIST

18.1 Right to Blacklist:
The Difinearts Collective L.L.P Company reserves the right to blacklist, suspend, or restrict the Artist from further association, exhibitions, sales, or collaborations in the event of material breach of this Agreement or misconduct by the Artist.

18.2 Grounds for Blacklisting:
Blacklisting may be invoked upon occurrence of any of the following events:
(i) submission of plagiarised, copied, or non-original Artwork;
(ii) breach of confidentiality or misuse of Company information;
(iii) failure to maintain minimum inventory or repeated non-compliance with obligations;
(iv) direct or indirect circumvention of the Difinearts Collective L.L.P Company leading to loss of business;
(v) misconduct, fraud, misrepresentation, or any act prejudicial to the reputation or goodwill of the Difinearts Collective L.L.P Company;
(vi) repeated failure to deliver or replace Artwork(s) within agreed timelines;
(vii) violation of intellectual property rights or third-party claims arising from the Artist’s work.

18.3 Effect of Blacklisting:
Upon blacklisting:
the Artist shall be immediately disqualified from all ongoing and future exhibitions, sales, and promotional activities conducted by the Difinearts Collective L.L.P Company; the Difinearts Collective L.L.P Company may remove, delist, and cease promotion of the Artist’s Artwork(s) from all platforms; all pending engagements may be terminated forthwith without any further liability on the Difinearts Collective L.L.P Company, subject to settlement of dues as per this Agreement.

18.4 Duration of Blacklisting:
The period of blacklisting shall be not less than one (1) year and may extend up to five (5) years, depending upon the severity of the breach, as determined reasonably by the Difinearts Collective L.L.P Company.

18.5 Notice and Opportunity to Respond:
Before blacklisting, the Difinearts Collective L.L.P Company shall issue a written notice to the Artist specifying the breach and providing seven (7) days’ opportunity to respond or cure the default, except in cases involving fraud, illegality, or reputational harm where immediate action may be taken.

ARTICLE 19: GENERAL AND MISCELLANEOUS PROVISIONS

19.1 Entire Agreement
This Agreement, together with all Schedules attached hereto, constitutes the entire agreement between the Parties with respect to its subject matter and supersedes all prior agreements, representations, and understandings.

19.2 Amendments
No modification, waiver, or amendment of this Agreement shall be binding unless made in writing and signed by duly authorised representatives of both Parties.

19.3 Confidentiality
Both Parties agree to keep the financial terms, commission rates, buyer identities, and other commercially sensitive terms of this Agreement strictly confidential.

19.4 Force Majeure
Neither Party shall be liable for failure to perform obligations arising from Force Majeure events. The affected Party shall promptly notify the other and use best efforts to mitigate impact.

19.5 Severability
If any provision of this Agreement is held invalid or unenforceable, the remaining provisions shall continue in full force and effect.

19.6 Notices
All notices shall be in writing and delivered by hand, registered post, or email (with read receipt) to the addresses set out in the signature block. Notices shall be deemed received: (a) on delivery if by hand; (b) five (5) business days after posting; or (c) on the next business day after email transmission.

ELECTRONIC EXECUTION

This Agreement is executed electronically under the Information Technology Act, 2000. By typing their full legal name and accepting this Agreement on the DIFinearts artist portal, the Artist signs it and agrees to be bound by it. The Company signs by publishing this Agreement on the portal and by approving the Artist's profile. The portal records the Artist's typed name, the date and time of signing, the version of this Agreement and a cryptographic fingerprint (SHA-256) of its text, and the Artist may download a signed copy at any time. Schedules A, B and G are completed and signed, including electronically, for each consignment.

SCHEDULE A: CONSIGNMENT & ARTWORK SPECIFICATION

This Schedule is incorporated into and forms part of the Artist–Difinearts Collective L.L.P Consignment Agreement.

Ref # | Artist Name | Title of Work | Medium / Materials | Dimensions (H×W×D) | Appraised / Min. Sale Value (INR)
________ | ________ | ________ | ________ | ________ | ________
________ | ________ | ________ | ________ | ________ | ________
________ | ________ | ________ | ________ | ________ | ________
________ | ________ | ________ | ________ | ________ | ________
Exhibition Period: From __________________ to __________________
Exhibition Venue(s): ________________________________________________
Territory: __________________________________________________________
Return Date: ________________________________________________________
Type of Consignment: [   ] Non-Exclusive   [   ] Exclusive
Rental / lease placement permitted for the Artworks above (Article 2.5): [   ] Yes   [   ] No

SCHEDULE B: PRIVATE CONSIGNMENT ADDENDUM

To be executed separately for each Private Consignment.

Artwork Reference: ________
Target Buyer / Buyer Category: ________
Minimum Acceptable Price (INR): ________
Confidentiality Requirements: ________
Reduced Commission Rate: ________
Validity Period: ________
Special Terms: ________

Difinearts Collective L.L.P – Authorised Signature: Artist Signature
Signature:: Signature:
Name & Designation:: Name & Designation:
Date:: Date:

SCHEDULE C: FINANCIAL AND COMMISSION TERMS

Commission (% of Net Sale Price retained by the Company): ____ %
Rental / lease income share payable to the Artist (Article 8.5): ____ % of net rental or lease charges received
Introductory Fee on Personal Sale (%): ____ % of Personal Sale Price
Minimum Sale Price — per Artwork: As stated in Schedule A
Payment Terms (Remittance to Artist): Within 30 days of receipt of cleared funds
Delivery Charges (Outbound): Borne by: [ ] Artist  [ ] Difinearts Collective L.L.P  [ ] Split
Delivery Charges (Return): Borne by: [ ] Artist  [ ] Difinearts Collective L.L.P
Third-Party Exhibition Charges: Borne by: [ ] Difinearts Collective L.L.P  [ ] Shared
Security Deposit (if applicable): INR ______________
Bank Account for Remittance: Name: ____________  Account No.: ____________  IFSC: ____________

SCHEDULE D: ORIGINALITY CERTIFICATE (TEMPLATE)

CERTIFICATE OF ORIGINALITY
I, _________________________________ (Artist's Full Name), hereby solemnly declare and certify that the Artwork titled "_______________________", created in _______ (Year), executed in _______________________ (Medium), measuring _______ H × _______ W × _______ D, bearing Reference No. _______________, is an entirely original work, solely conceived, designed, and executed by me. It is not a copy, reproduction, or derivative of any third party's intellectual property. I am the sole and undivided owner of all copyright and title therein.
Artist Signature: _____________________________   Date: _______________
Artist Printed Name: _________________________
Witnessed by: ________________________________   Date: _______________

SCHEDULE E: CONDITION REPORT (AT DELIVERY / RETURN)

Artwork Title: ________________________________   Artist: ______________________________
Reference ID: ________________________________   Date of Inspection: ___________________
Inspection Type: [ ] On Delivery   [ ] On Return

I. SURFACE CONDITION
[ ] Pristine — No visible defects, scratches, or fading.
[ ] Scratches/Abrasions — Location: ______________________________
[ ] Cracking/Craquelure — Location: ______________________________
[ ] Discolouration/Fading — Due to: [ ] UV Light  [ ] Moisture  [ ] Unknown
[ ] Staining/Spots — Describe: ______________________________

II. STRUCTURAL CONDITION
Frame/Mounting: [ ] Secure  [ ] Loose  [ ] Dented  [ ] Scratched
Canvas Tension: [ ] Taut  [ ] Sagging  [ ] Distorted
Backing/Dust Cover: [ ] Intact  [ ] Torn  [ ] Missing

III. PHOTOGRAPHIC DOCUMENTATION
[ ] High-resolution photos taken of the front, back, and all four corners.
[ ] Close-up photos taken of all noted defects.

IV. ENVIRONMENTAL CHECK (On Delivery)
Direct Sunlight? [ ] Yes  [ ] No
Proximity to HVAC/Vents? [ ] Yes  [ ] No
Wall Material: [ ] Drywall  [ ] Concrete  [ ] Wood  [ ] Other: _______________

V. AUTHORISED SIGN-OFF
Delivered/Returned by (Difinearts Collective L.L.P Representative): _____________________  Date: _________
Accepted/Verified by (Artist or Representative): __________________________  Date: _________

SCHEDULE F: CERTIFICATE OF TRANSFER OF OWNERSHIP

This is to certify that the Artwork described below has been transferred in title and ownership to the Buyer named herein. The Difinearts Collective L.L.P, acting solely as a mediating authority and authorised facilitator between the Artist and the Buyer, has facilitated this transfer pursuant to the Artist–Difinearts Collective L.L.P Consignment Agreement. The Difinearts Collective L.L.P does not transfer any ownership rights of its own but acts exclusively as the intermediary through which the Artist's ownership is conveyed to the Buyer.

Artwork Title: ______________     Artist: ______________
Reference No.: ______________     Medium: ______________
Dimensions: ______________     Year Created: ______________
Sale Price (INR): ______________     Date of Sale: ______________
Buyer's Name: ______________     Buyer's Address: ______________
By accepting this Certificate, the Buyer acknowledges and agrees that: (i) title to and ownership of the Artwork passes from the Artist to the Buyer upon receipt of this Certificate and confirmation of full payment, with the Difinearts Collective L.L.P acting solely as the mediating and facilitating authority in this transfer; (ii) the Difinearts Collective L.L.P bears no independent ownership interest in the Artwork and executes this transfer strictly in its capacity as the Artist's authorised mediating agent; (iii) the Artist retains all copyright, moral rights, and intellectual property rights in the Artwork notwithstanding this transfer of physical title; and (iv) any future resale of the Artwork by the Buyer shall be subject to the Artist's resale royalty rights as may be applicable under law or as separately agreed in writing.
For Difinearts Collective L.L.P (Mediating Authority & Authorised Agent of Artist): __________________   Date: _______________
Artist Signature (Transferring Owner): ________________________   Date: _______________
Buyer Signature (Receiving Owner): ____________________________   Date: _______________

SCHEDULE G: EXHIBITION SCHEDULE

Exhibition Name: ________
Venue Address: ________
Exhibition Day (Opening): ________
Artwork Receiving Day: ________
De-installation Date: ________
Artworks Included (Ref Nos.): ________
Reserve / Minimum Prices: ________
Special Display Instructions: ________
Delivery Charges (Who Bears): ________

Difinearts Collective L.L.P – Authorised Signature: Artist Signature
Signature:: Signature:
Name & Designation:: Name & Designation:
Date:: Date:$body$, true);
end $do$;

-- ---------------------------------------------------------------------------
-- 3. Artist NDA
-- ---------------------------------------------------------------------------
do $do$
declare v int;
begin
  select coalesce(max(version), 0) + 1 into v from public.legal_documents where slug = 'artist-nda';
  update public.legal_documents set is_current = false where slug = 'artist-nda';
  insert into public.legal_documents (slug, title, version, body, is_current)
  values ('artist-nda', 'Artist Non-Disclosure Agreement', v, $body$ARTIST NON-DISCLOSURE AND CONFIDENTIALITY AGREEMENT

THIS AGREEMENT
This Artist Non-Disclosure and Confidentiality Agreement (“Agreement”) is executed electronically on the date on which the Artist signs it on the DIFinearts artist portal, as recorded in the signature record.

BETWEEN
DIFINEARTS COLLECTIVE L.L.P, a limited liability partnership incorporated under the Limited Liability Partnership Act, 2008 and having its Registered Office at 100 Shivalik Apartments, Alaknanda, New Delhi 110019 (hereinafter referred to as the “Company” or “Disclosing Party”, which expression shall, unless repugnant to the context, include its successors, affiliates, subsidiaries and permitted assigns).
AND
The artist whose full name, email address, phone number and city are recorded in the artist’s account on the DIFinearts artist portal, and who signs this Agreement electronically on the portal, being empanelled as an artist with the Difinearts Collective L.L.P under the Artist–Company Consignment, Exhibition and Services Agreement (the “Consignment Agreement”) (hereinafter referred to as the “Artist” or “Receiving Party”, which expression shall include his/her legal heirs, representatives and permitted assigns).
The Difinearts Collective L.L.P and the Artist shall hereinafter be collectively referred to as the “Parties.” Difinearts Collective L.L.P shall also be referred to as the “Company” or “Company’s” throughout this agreement.
RECITALS: WHEREAS:
A. The Difinearts Collective L.L.P Company is engaged in the business of creation, development, promotion, licensing and commercialization of artworks, creative content, artistic designs, digital artwork and related intellectual property.
B. During the course of engagement, the Difinearts Collective L.L.P Company may disclose certain confidential and proprietary information to the artist. The purpose of this Agreement is to protect such information from unauthorized disclosure or misuse.
C. The Difinearts Collective L.L.P Company desires to protect such confidential information and intellectual property from unauthorized use or disclosure.
D. The Artist agrees to be bound by the terms and obligations contained herein.
NOW THEREFORE, in consideration of the mutual covenants contained herein, the Parties agree as follows:

1. DEFINITIONS
The Artist acknowledges that during the course of engagement with the Difinearts Collective L.L.P Company, he/she will gain access to confidential, proprietary and commercially sensitive information including artwork, creative concepts, trade secrets, and strategic business data.
The purpose of this Agreement is to ensure absolute confidentiality and protection of the Difinearts Collective L.L.P Company’s intellectual property and business information.
“Confidential Information” means all non-public information of or about the Company, in any form (written, oral, electronic or otherwise), including the categories listed in Schedule A, trade secrets, artwork drafts and files, client and buyer details, pricing, financial records, business plans and marketing strategies, but excluding information described in Clause 4A.

2. PURPOSE OF THIS AGREEMENT
The purpose of this Agreement is to:
Protection of Confidential Information The primary intent of this Agreement is to establish a rigorous framework for the safeguarding of the Company’s Confidential Information. This includes, but is not limited to, trade secrets, proprietary data, financial records, client lists, and strategic business plans. The Artist acknowledges that such information constitutes a valuable, special, and unique asset of the Company, and hereby agrees to maintain absolute secrecy and refrain from any unauthorized disclosure or use of said information for the duration of their engagement and thereafter.
Safeguarding of Intellectual Property This Agreement serves to protect the Company’s Intellectual Property, being its trademarks, brand identity, website and artist portal, software, marketing collateral, client and buyer information, business methods and other materials created by or for the Company (the “Company Materials”). The Artist’s own artworks, and the copyright and moral rights in them, belong to the Artist as set out in the Consignment Agreement, and nothing in this Agreement transfers them to the Company.
All inventions, discoveries, improvements, and copyrightable works—whether or not patentable or registrable—conceived or developed by the Artist within the scope of their engagement are deemed "works made for hire." The Artist hereby irrevocably assigns all rights, titles, and interests in such IP to the Difinearts Collective L.L.P Company, ensuring the Company’s exclusive right to exploit, license, and defend its technological and creative innovations.
Prevention of Asset Misuse To maintain the integrity of the Difinearts Collective L.L.P Company’s market position, this Agreement prohibits the unauthorized use or misappropriation of Artistic and Commercial Assets. This provision extends to trademarks, brand identities, marketing collateral, and creative designs. The Artist is strictly prohibited from utilizing these assets for personal gain or in any manner that conflicts with the Company’s commercial interests, ensuring that the goodwill and reputation of the Company remain uncompromised by internal negligence or external competitive exploitation.
Establishment of Legal Obligations Finally, this Agreement is executed to impose clear, binding Legal Obligations upon the Artist. By entering into this Agreement, the Artist assumes a duty of confidentiality and care toward the Difinearts Collective L.L.P Company. These obligations provide the Difinearts Collective L.L.P Company with necessary legal recourse, including but not limited to injunctive relief and monetary damages, in the event of a breach of contract. This ensures that the rights of the
Difinearts Collective L.L.P Company are enforceable under the governing jurisdiction and that the Artist is fully apprised of the consequences of non-compliance.
3. Trade Secrets "Trade Secrets" shall encompass all confidential, proprietary, and high-value information, including but not limited to the Difinearts Collective L.L.P Company’s artistic techniques and creative production processes. This includes any specialized methodologies, "know-how," and unique workflows utilized in the creation and execution of the Company’s artistic output.
Such processes are recognized as providing a distinct competitive advantage and are subject to reasonable efforts by the Company to maintain their absolute secrecy.
Furthermore, this definition extends to all proprietary artistic methods and unique design systems developed or refined by the Company. This includes structured frameworks, stylistic algorithms, and systematic approaches to visual composition that are not generally known or readily ascertainable by the public or competitors. These systems constitute the core intellectual capital of the Company and are protected as trade secrets to the fullest extent permitted under applicable law.
Finally, "Trade Secrets" shall include the Difinearts Collective L.L.P Company’s strategic business methodologies, specifically focusing on proprietary client acquisition methods and business development tactics. These include specialized lead-generation processes, niche market identification strategies, and custom-tailored engagement protocols that enable the Company to secure and maintain its market position. The Artist acknowledges that these methods are of significant economic value and that any misappropriation thereof would constitute a material breach of confidentiality.
Trade secrets shall remain confidential perpetually.

4. OBLIGATIONS OF CONFIDENTIALITY
The Artist acknowledges and agrees to maintain the strict confidentiality of all Confidential Information obtained during the course of their engagement. Confidential Information shall include, but is not limited to, any proprietary data, trade secrets, business strategies, client details, financial information, and any other sensitive materials not publicly available.
The Artist shall not disclose, reveal, or permit access to any Confidential Information to any third party without the prior express written consent of the Company. This obligation extends beyond the term of engagement and remains in effect for the period stated in Clause 9 (and, for Trade Secrets, as stated in Clause 3), unless otherwise agreed in writing by the Company.
The Artist agrees to use Confidential Information solely for the purpose of exercising their rights and performing their obligations under the Consignment Agreement. Such information shall not be exploited for personal gain, nor used in any manner that could be detrimental to the interests of the Company.
The Artist shall exercise at least the same degree of care in protecting Confidential Information as is used to protect their own confidential or proprietary information, but in no event less than reasonable care. This includes implementing appropriate safeguards to prevent any unauthorized access, disclosure, or use of such information.

4A. EXCLUSIONS
The obligations in this Agreement do not apply to information that the Artist can show: (a) is or becomes publicly available other than through the Artist’s breach; (b) was lawfully known to the Artist before it was disclosed by the Company; (c) is independently developed by the Artist without use of Confidential Information; or (d) is required to be disclosed by law, regulation or court order, provided that the Artist gives the Company prompt written notice where the law permits so that the Company may seek protection.

5. INTELLECTUAL PROPERTY OWNERSHIP
The Company owns all intellectual property rights in the Company Materials. The Artist shall not use, copy or adapt the Company Materials except as the Consignment Agreement or the Company permits in writing. The Artist retains ownership of the copyright and moral rights in the Artist’s own artworks, as set out in the Consignment Agreement. Nothing in this Agreement assigns any of the Artist’s copyright to the Company.
The Company shall be the exclusive owner of the intellectual property rights in the Company Materials.
6. ARTIST’S COPYRIGHT RETAINED
The Artist retains all copyright and intellectual property rights worldwide in the Artist’s own artworks. The Company holds only the limited licence granted by the Artist in the Consignment Agreement. No assignment of copyright is made by this Agreement.

7. USE OF ARTWORK IMAGES
The Company may reproduce, publish and display images of the Artist’s artworks only as permitted by the licence in the Consignment Agreement. Nothing in this Agreement gives the Company any wider right in the Artist’s artworks. Photographs, catalogue layouts and other materials made by the Company itself remain Company Materials.
8. THE ARTIST’S OWN PORTFOLIO
The Artist may show their own artworks, including works consigned to the Company, in their portfolio and on their own websites and social media, subject to any exclusivity, confidentiality or private-consignment terms in the Consignment Agreement. The Artist shall not disclose Confidential Information in doing so, including buyer identities, pricing, and the Company’s unannounced exhibition or business plans.

9. CONFIDENTIALITY PERIOD
The Artist shall maintain confidentiality:
During the course of engagement with The Difinearts Collective L.L.P Company, the artist shall not disclose any confidential information to any person or entity without prior written consent.
Even after termination, resignation, or completion of services, the artist shall not disclose, share, or utilize any confidential information of the Difinearts Collective L.L.P Company for a period of TWO (2) YEARS.
This obligation shall survive termination of the working relationship between the Parties.
However, trade secrets shall remain confidential forever.

10. NO RECORDING OR UNAUTHORIZED DOCUMENTATION
The artist shall not record, photograph, video capture or digitally reproduce any confidential meetings, presentations, artworks or discussions without the prior written consent of the Difinearts Collective L.L.P Company.

11. END OF ENGAGEMENT
Either party may end the Artist’s empanelment with the Company as provided in the Consignment Agreement. This Agreement continues to apply after the engagement ends, as stated in Clauses 9 and 12.
Throughout the notice period, the Artist must fulfil all duties, protect Confidential Information and Intellectual Property, and cooperate with the Company in transitioning responsibilities, including returning company property and signing necessary documents.
Failure to provide full notice may result in forfeiting certain benefits, in accordance with labour laws.

12. RETURN OR DESTRUCTION OF CONFIDENTIAL INFORMATION
Upon termination of engagement or upon request by The Difinearts Collective L.L.P Company, the artist shall: i. ii.
Return all confidential documents, materials, Passwords and access credentials, Storage devices, Creative drafts, files, artwork drafts and digital data.
Permanently delete any electronic copies in his/her possession.

13. NON-DISPARAGEMENT
The Artist agrees not to make or share any negative, misleading, or harmful comments about the Difinearts Collective L.L.P Company, its leaders, or staff during and after their engagement. This includes all types of communication, especially on social media, online platforms, or in public statements, that could hurt The Difinearts Collective L.L.P Company’s reputation. The Artist understands that their online and public comments can have longlasting effects and must be respectful and truthful. They also agree not to speak publicly about The Difinearts Collective L.L.P Company’s internal matters or proprietary information without prior approval, unless legally required, in which case they will notify The Difinearts Collective L.L.P Company promptly.

14. BREACH AND REMEDIES
The artist acknowledges that unauthorized disclosure of Confidential Information may cause irreparable harm to The Difinearts Collective L.L.P Company.
In case of breach:
1. The Difinearts Collective L.L.P Company shall be entitled to injunction, damages and other legal remedies.
2. The artist shall indemnify and compensate The Difinearts Collective L.L.P Company for any financial loss, legal costs, reputational damage or liability arising from such breach.

15. LIQUIDATED DAMAGES
In the event of breach of this Agreement, the Artist shall be liable to pay ₹25,00,000 (Rupees Twenty-Five Lakhs Only) as liquidated damages, without prejudice to other remedies available under law.

16. INJUNCTIVE RELIEF
The Difinearts Collective L.L.P Company shall be entitled to seek injunction or equitable relief to prevent unauthorized disclosure or misuse of Confidential Information.

17. INTERIM RELIEF
The Difinearts Collective L.L.P Company may approach a competent court under Section 9 of the Arbitration and Conciliation Act, 1996 for interim protection including injunctions and preservation of intellectual property.

18. INDEMNIFICATION
The Artist shall indemnify and hold harmless The Difinearts Collective L.L.P Company against any losses, damages or liabilities caused due to breach of this Agreement.

19. GOVERNING LAW & ARBITRATION
This Agreement shall be governed by the laws of India. Any dispute arising under this Agreement shall be resolved through arbitration under the Arbitration and Conciliation Act, 1996.
Seat of Arbitration: New Delhi Language: English

20. SEVERABILITY
If any provision of this Agreement is declared invalid or unenforceable by a court of competent jurisdiction, the remaining provisions shall continue in full force and effect.

21. ENTIRE AGREEMENT
This Agreement constitutes the entire understanding between the Parties regarding confidentiality.

ELECTRONIC EXECUTION

This Agreement is executed electronically under the Information Technology Act, 2000. By typing their full legal name and accepting this Agreement on the DIFinearts artist portal, the Artist signs it and agrees to be bound by it. The Company signs by publishing this Agreement on the portal and by approving the Artist’s profile. The portal records the Artist’s typed name, the date and time of signing, the version of this Agreement and a cryptographic fingerprint (SHA-256) of its text, and the Artist may download a signed copy at any time.

SCHEDULE A — TYPES OF CONFIDENTIAL INFORMATION

1. Artwork drafts
2. Digital artwork files
3. Creative concepts
4. Client details
5. Business plans
6. Financial records
7. Marketing strategies

SCHEDULE B — ARTIST UNDERTAKING

I, the Artist signing electronically on the DIFinearts artist portal, hereby declare that:
1. I have read and understood the provisions of this Agreement.
2. I agree to maintain confidentiality of all Difinearts Collective L.L.P information.
3. I agree not to misuse any intellectual property belonging to the Difinearts Collective L.L.P.
Signed electronically on the DIFinearts artist portal. The signature record shows the Artist’s name and the date and time of signing.$body$, true);
end $do$;

-- Check: should list artist-agreement, artist-nda and terms-of-use as current.
select slug, title, version, is_current, length(body) as characters
from public.legal_documents order by slug, version;
