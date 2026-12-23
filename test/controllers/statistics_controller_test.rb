require "test_helper"

class StatisticsControllerTest < ActionDispatch::IntegrationTest
  test "should require login" do
    get statistics_url
    assert_redirected_to new_session_url
  end

  test "everyone sees this year's numbers, the chart and when the call-outs come" do
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get statistics_url
    end
    assert_response :success
    assert_select "h1", "Statistik"
    assert_select "p", /1\. januar – 15\. december 2026 · året er ikke slut/
    assert_select "#key_numbers", /Udrykninger\s+2/ # the two fixture call-outs
    assert_select "#key_numbers", /Ingen tal for 2025/
    assert_select "#over_the_year svg[aria-label=?]", "Udrykninger pr. måned 2026"
    assert_select "#over_the_year [data-view=total][hidden]"
    # Both fixture call-outs were on a Monday at 14:09 Copenhagen time.
    assert_select "#when [aria-label=?]", "Mandag kl. 12–15: 2"
    assert_select "#when", /Travleste ugedag\s+Mandag/
    # No year before the first call-out, and no year after this one.
    assert_select "a[aria-label=?]", "Forrige år", count: 0
    assert_select "a[aria-label=?]", "Næste år", count: 0
  end

  test "another year, with arrows to the years that have call-outs" do
    Incident.create!(occurred_at: Time.zone.local(2025, 5, 1, 10), compensation: 3)
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get statistics_url(aar: 2025)
      assert_select "p", /1\. januar – 31\. december 2025/
      assert_select "a[aria-label=?][href=?]", "Næste år", statistics_path(aar: 2026)
      assert_select "a[aria-label=?]", "Forrige år", count: 0

      get statistics_url
      assert_select "#key_numbers", /mod 1 i samme periode 2025/
      assert_select "a[aria-label=?][href=?]", "Forrige år", statistics_path(aar: 2025)

      get statistics_url(aar: 1999)
      assert_select "b", "2025", "a year before the first call-out shows the first year"
    end
  end

  test "the categories, and one of them on its own" do
    2.times { |i| Incident.create!(occurred_at: Time.zone.local(2026, 5, 1 + i, 23), compensation: 3, category_id: 14) }
    Incident.create!(occurred_at: Time.zone.local(2026, 6, 1, 10), compensation: 3, category_id: 2)
    Incident.where.not(category_id: [ 2, 14 ]).update_all(category_id: nil)
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get statistics_url
      assert_select "#categories a[data-turbo-frame=category]", 3
      assert_select "#categories a[aria-current=true][href=?]", statistics_path(aar: 2026, kategori: 14), /Brandalarm\s+2\s+40%/
      assert_select "turbo-frame#category h2", "Brandalarm"
      assert_select "turbo-frame#category", /Andel af alle\s+40%\s+2 af 5.*Travleste måned\s+Maj.*Om natten\s+100%\s+alle udrykninger: 40%/m

      get statistics_url(kategori: 2)
      assert_select "turbo-frame#category h2", "Trafik ulykke"
      get statistics_url(kategori: "")
      assert_select "turbo-frame#category h2", "Uden kategori"
      get statistics_url(kategori: "999")
      assert_select "turbo-frame#category h2", "Brandalarm", "one that isn't there shows the most used"

      get yearly_statistics_url
      assert_select "#categories tbody tr", 3
      assert_select "#categories tbody tr:first-child", /Brandalarm\s+2\s+2/
    end
  end

  test "Vis alle, when there are more than ten categories" do
    ids = Incident::VALID_CATEGORY_IDS.first(12)
    ids.each_with_index { |id, i| Incident.create!(occurred_at: Time.zone.local(2026, 5, 1 + i, 10), compensation: 3, category_id: id) }
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get statistics_url
      assert_select "#categories a[hidden]", { minimum: 2 }
      assert_select "#categories button[aria-expanded=false]", /Vis alle/
      get statistics_url(kategori: ids.max)
      assert_select "#categories a[hidden]", 0, "open when the picked one is further down"
      assert_select "#categories a[aria-current=true]", 1

      Incident.destroy_all
      get statistics_url
      assert_response :success
      assert_select "#categories", 0
    end
  end

  test "several years side by side" do
    [ 2020, 2023, 2023, 2024 ].each { |year| Incident.create!(occurred_at: Time.zone.local(year, 5, 1, 10), compensation: 3) }
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get yearly_statistics_url
      assert_response :success
      assert_select "p", /2022 – 15\. december 2026 · 2026 er ikke slut/
      assert_select "a[aria-current=page]", "Flere år"
      assert_select "a[aria-current=page]", "5 år"
      assert_select "#key_numbers", /Udrykninger i alt\s+5/ # the three here and the two fixtures
      assert_select "#key_numbers", /I gennemsnit pr\. år\s+1\s+4 hele år, 2022–2025/
      assert_select "#key_numbers", /Travleste år\s+2023/
      assert_select "#key_numbers", /Travleste måned\s+Maj/
      assert_select "#year_by_year [data-view=count] a", 5
      assert_select "#year_by_year [data-view=hours][hidden]"
      assert_select "#month_by_month [data-tip^=?]", "Maj 2023", text: "2"
      assert_select "#side_by_side tbody tr", 5
      assert_select "#side_by_side a[href=?]", statistics_path(aar: 2023), text: "2023"

      get yearly_statistics_url(periode: 3)
      assert_select "#side_by_side tbody tr", 3
      get yearly_statistics_url(periode: "alle")
      assert_select "#side_by_side tbody tr", 7
    end
  end

  test "several years while there is only one" do
    sign_in_as(users(:two))
    travel_to Time.zone.local(2026, 12, 15, 12) do
      get yearly_statistics_url
      assert_response :success
      assert_select "nav[aria-label=Periode]", 0, "nothing to choose between"
      assert_select "#key_numbers", /Første år er ikke slut/

      Incident.destroy_all
      get yearly_statistics_url
      assert_response :success
      assert_select "#key_numbers", /Ingen udrykninger/
    end
  end
end
