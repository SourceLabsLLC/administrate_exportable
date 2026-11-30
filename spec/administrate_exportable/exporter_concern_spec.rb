require "rails_helper"

RSpec.describe "Exporter Concern", type: :request do
  describe "GET export" do
    it "returns a csv file" do
      get export_admin_users_url(format: :csv)

      expect(response.header["Content-Type"]).to include "text/csv"
    end

    it "calls ExporterService" do
      expect(AdministrateExportable::ExporterService).to receive(:csv)
        .with(an_instance_of(UserDashboard), User, User.all)

      get export_admin_users_url(format: :csv)
    end

    it "exports only records matching the search term" do
      User.create(first_name: "John", last_name: "Doe", email: "john@email.com")
      User.create(first_name: "Jane", last_name: "Roe", email: "jane@email.com")

      get export_admin_users_url(format: :csv, search: "Jane")

      rows = CSV.parse(response.body)
      expect(rows.size).to eq 2
      expect(rows[1][1]).to eq "Jane"
    end

    it "uses the controller's filter_resources to apply custom search" do
      User.create(first_name: "John", last_name: "Doe", email: "john@email.com")
      User.create(first_name: "Jane", last_name: "Roe", email: "jane@email.com")
      allow_any_instance_of(Admin::UsersController).to receive(:filter_resources)
        .with(anything, search_term: "custom")
        .and_return(User.where(last_name: "Roe"))

      get export_admin_users_url(format: :csv, search: "custom")

      rows = CSV.parse(response.body)
      expect(rows.size).to eq 2
      expect(rows[1][2]).to eq "Roe"
    end

    it "exports records in the sort order selected on the index page" do
      User.create(first_name: "Anna", last_name: "Abe")
      User.create(first_name: "Zoe", last_name: "Zed")
      User.create(first_name: "Mike", last_name: "Moe")

      get export_admin_users_url(format: :csv, user: {order: "first_name", direction: "desc"})

      expect(CSV.parse(response.body).drop(1).map { |row| row[1] }).to eq %w[Zoe Mike Anna]
    end

    it "exports only headers when the search has no results" do
      get export_admin_users_url(format: :csv, search: "nobody")

      expect(response).to have_http_status(:ok)
      expect(CSV.parse(response.body).size).to eq 1
    end
  end

  describe "GET index" do
    it "renders an export link that bypasses Turbolinks/Turbo" do
      get admin_users_url(search: "John")

      link = Nokogiri::HTML(response.body).at_css("a[href*='/admin/users/export.csv']")
      expect(link).to be_present
      expect(link["href"]).to include("search=John")
      expect(link["data-turbolinks"]).to eq "false"
      expect(link["data-turbo"]).to eq "false"
    end
  end
end
